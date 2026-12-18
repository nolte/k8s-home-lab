# Mastodon

<!--description-start-->
Federated social network server. Two Argo CD Applications:

- `mastodon-backing`: PostgreSQL (CloudNativePG `Cluster`) and Valkey
- `mastodon`: the Mastodon chart itself
<!--description-end-->

<!--header-start-->
**Namespace:** `mastodon`  
**Deployment:** Helm, [mastodon/mastodon](https://github.com/mastodon/chart) plus [valkey](https://github.com/valkey-io/valkey-helm) and CloudNativePG  
**Web:** [joinmastodon.org](https://joinmastodon.org/)  
<!--header-end-->

## Tasks

Defined in [`Taskfile.yml`](./Taskfile.yml), included in the root Taskfile as `mastodon:`.

<!--tasks-start-->
| Task | Purpose |
|------|---------|
| `task mastodon:recreate` | Recreate the kind cluster with a plain Argo CD (`platform:recreate-base`), then run `mastodon:secrets` and `mastodon:serviceset`. |
| `task mastodon:secrets` | Create the `mastodon` namespace and the `mastodon-secrets` secret with generated values; keeps an existing secret. |
| `task mastodon:serviceset` | Apply the CloudNativePG and Mastodon Applications (`src/clusters/kind-local-mastodon`) to the current cluster. Needs Argo CD and the secret; kind settings only. |
<!--tasks-end-->

## Local kind cluster

`src/clusters/kind-local-mastodon` runs this on plain Argo CD: no ingress
controller, no MinIO. Media goes to local volumes (`deploy/kustomize/media-pvc`)
and a Caddy pod (`deploy/kustomize/tls-proxy`) terminates TLS on the node's
port 443 with a self-signed certificate, because Mastodon serves its web UI
only over https on the local domain.

The Applications read `master` of this repository, so push changes first.

1. Create the cluster, the `mastodon-secrets` secret and the Applications:

   ```sh
   task mastodon:recreate
   ```

2. Wait until everything runs. The `mastodon-db-prepare` job fails a few
   times while PostgreSQL starts; Argo CD retries it.

   ```sh
   kubectl -n argocd get applications
   kubectl -n mastodon get cluster,pods
   ```

3. Point the local domain at the kind node:

   ```sh
   echo "127.0.0.1 mastodon.local" | sudo tee -a /etc/hosts
   ```

4. Create the admin account. The address needs a domain with a real MX
   record (`mastodon.local` is rejected as unreachable); no mail is sent.
   The command prints the generated password. The account has to be
   approved separately, `--confirmed` does not do that.

   ```sh
   kubectl -n mastodon exec deploy/mastodon-web -- \
     tootctl accounts create admin --email <address> --confirmed --role Owner
   kubectl -n mastodon exec deploy/mastodon-web -- \
     tootctl accounts approve admin
   ```

5. Open <https://mastodon.local>, accept the certificate warning and log in
   with the address and password from step 4.

## Prerequisites

- `cloudnative-pg` operator (`src/applications/cloudnative-pg`)
- MinIO tenant (`src/applications/minio`) with a `mastodon` bucket and an
  access key that may read and write it:

```
mc alias set lab http://minio.minio.svc "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"
mc mb lab/mastodon
mc anonymous set download lab/mastodon
mc admin user add lab mastodon "$S3_SECRET_ACCESS_KEY"
mc admin policy attach lab readwrite --user mastodon
```

## Secret

The PostgreSQL credentials are not part of this secret; CloudNativePG
generates `mastodon-postgresql-app`.

The VAPID keys are a P-256 key pair, not random bytes; generate them with
`bundle exec rake mastodon:webpush:generate_vapid_key` in the Mastodon image
(or see the `secrets` task in `Taskfile.yml`).

```
kubectl create namespace mastodon

kubectl create secret generic mastodon-secrets \
  -n mastodon \
  --from-literal=secret-key-base="$(openssl rand -hex 64)" \
  --from-literal=vapid-private-key="$VAPID_PRIVATE_KEY" \
  --from-literal=vapid-public-key="$VAPID_PUBLIC_KEY" \
  --from-literal=are-primary-key="$(openssl rand -hex 32)" \
  --from-literal=are-deterministic-key="$(openssl rand -hex 32)" \
  --from-literal=are-derivation-salt="$(openssl rand -hex 32)" \
  --from-literal=s3-access-key-id="mastodon" \
  --from-literal=s3-secret-access-key="$S3_SECRET_ACCESS_KEY" \
  --from-literal=redis-password="$(openssl rand -base64 32)"
```
