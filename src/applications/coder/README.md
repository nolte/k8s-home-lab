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

3. Create the admin account (skip if it exists):

   ```sh
   kubectl -n coder exec deploy/coder -- coder login http://localhost:8080 \
     --first-user-username admin \
     --first-user-email admin@example.com \
     --first-user-password "<password>" \
     --first-user-trial=false
   ```

4. Push the `portfolio` template from
   [`templates/portfolio`](templates/portfolio). It needs an API token:
   create one under *Account → Tokens* in the dashboard, or with
   `kubectl -n coder exec deploy/coder -- coder tokens create` right after
   step 3.

   ```sh
   CODER_SESSION_TOKEN=<token> task platform:coder-template-push
   ```

   Edit the template in this repository, not in the dashboard: the next push
   replaces dashboard edits. Workspaces run as pods in the `coder-workspaces`
   namespace and may deploy to `coder-dev`; see the template's README.

5. Open <http://kind-control-plane:30080>, log in and create a workspace from the
   `portfolio` template and pick the repository. The first start pulls a large
   workspace image. To push, run `gh auth login` once in the workspace with a
   personal access token; the login stays on the workspace's state volume.

## Prerequisites

- `cloudnative-pg` operator (`src/applications/cloudnative-pg`)
