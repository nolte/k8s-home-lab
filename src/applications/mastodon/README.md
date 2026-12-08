# mastodon

Two Argo CD Applications:

- `mastodon-backing`: PostgreSQL (CloudNativePG `Cluster`) and Valkey
- `mastodon`: the Mastodon chart itself

## Local kind cluster

`src/clusters/kind-local-mastodon` runs this without MinIO, ingress or TLS;
`task platform:recreate-mastodon` creates the cluster and the secret below.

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
(or see the `mastodon-secrets` task in `.taskfiles/platform.yml`).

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
