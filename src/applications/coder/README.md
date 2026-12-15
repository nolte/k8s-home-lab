# coder

[Coder](https://coder.com/) remote development environments. One Argo CD
Application `coder` with two sources:

- PostgreSQL (CloudNativePG `Cluster`, `deploy/kustomize/database`)
- the Coder chart itself

CNPG generates `coder-postgresql-app`; Coder reads its connection URL from the
`uri` key. No further secret is needed. Coder restarts a few times until the
database accepts connections.

`CODER_ACCESS_URL` is left unset, so the chart uses
`http://coder.coder.svc.cluster.local`: the workspace agents reach Coder
through it from inside the cluster.

## Local kind cluster

`src/clusters/kind-local-coder` runs this on plain Argo CD without ingress.
The Coder service is a `NodePort` on 30080, which `hack/kind.yaml` maps to the
host. The cluster sets `CODER_ACCESS_URL=http://kind-control-plane:30080`: inside
the cluster the kind node name resolves through Docker's DNS to the node, on the
host it needs an `/etc/hosts` entry:

```sh
echo "127.0.0.1 kind-control-plane" | sudo tee -a /etc/hosts
```

The Applications read `master` of this repository, so push changes first.

1. Create the cluster and the Applications:

   ```sh
   task platform:recreate-coder
   ```

2. Wait until Coder runs:

   ```sh
   kubectl -n argocd get applications
   kubectl -n coder get cluster,pods
   ```

3. Create the admin account and the Kubernetes template. Workspaces run as
   pods in the `coder` namespace, which the chart's service account may
   manage.

   ```sh
   kubectl -n coder exec deploy/coder -- sh -c '
     coder login http://localhost:8080 \
       --first-user-username admin \
       --first-user-email admin@example.com \
       --first-user-password "<password>" \
       --first-user-trial=false
     coder templates init --id kubernetes /tmp/kubernetes
     coder templates push kubernetes -d /tmp/kubernetes \
       --variable use_kubeconfig=false --variable namespace=coder --yes
   '
   ```

4. Open <http://kind-control-plane:30080>, log in and create a workspace from the
   `kubernetes` template. The first start pulls a large workspace image.

## Prerequisites

- `cloudnative-pg` operator (`src/applications/cloudnative-pg`)
