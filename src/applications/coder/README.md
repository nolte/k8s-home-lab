# coder

<!--description-start-->
[Coder](https://coder.com/) remote development environments. One Argo CD
Application `coder` with three sources:

- PostgreSQL (CloudNativePG `Cluster`, `deploy/kustomize/database`)
- the Coder chart itself
- the workspace namespaces and their RBAC (`deploy/kustomize/workspaces`)
<!--description-end-->

<!--header-start-->
**Deployment:** Helm, [coder/coder](https://github.com/coder/coder/tree/main/helm/coder) plus CloudNativePG  
**Web**: [coder.com/docs](https://coder.com/docs)  
<!--header-end-->

CNPG generates `coder-postgresql-app`; Coder reads its connection URL from the
`uri` key. No further secret is needed. Coder restarts a few times until the
database accepts connections.

`CODER_ACCESS_URL` is left unset, so the chart uses
`http://coder.coder.svc.cluster.local`: the workspace agents reach Coder
through it from inside the cluster.

## Tasks

Defined in [`Taskfile.yml`](./Taskfile.yml), included in the root Taskfile as `coder:`.

<!--tasks-start-->
| Task | Purpose |
|------|---------|
| `task coder:recreate` | Recreate the kind cluster with a plain Argo CD (`platform:recreate-base`), then run `coder:serviceset`. |
| `task coder:serviceset` | Apply the CloudNativePG and Coder Applications (`src/clusters/kind-local-coder`) to the current cluster. Needs Argo CD; kind settings only (node port 30080, kind access URL). |
| `CODER_SESSION_TOKEN=<token> task coder:template-push [TEMPLATE=<name>]` | Push a template from `templates/` to Coder (default `portfolio`); for `cluster-admin` it also sets the one-hour idle stop. |
<!--tasks-end-->

## Local kind cluster

`src/clusters/kind-local-coder` runs this on plain Argo CD without ingress.
The Coder service is a `NodePort` on 30080, which `hack/kind.yaml` maps to the
host. The cluster sets `CODER_ACCESS_URL=http://kind-control-plane:30080`: inside
the cluster the kind node name resolves through Docker's DNS to the node, on the
host it needs an `/etc/hosts` entry:

<!--hosts-start-->
```sh
echo "127.0.0.1 kind-control-plane" | sudo tee -a /etc/hosts
```
<!--hosts-end-->

The Applications read `master` of this repository, so push changes first.

<!--setup-start-->
1. Create the cluster and the Applications:

   ```sh
   task coder:recreate
   ```

   The same in two steps, e.g. to redeploy Coder on a running kind cluster:

   ```sh
   task platform:recreate-base   # kind cluster with a plain Argo CD
   task coder:serviceset         # CloudNativePG and Coder Applications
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

4. Push the `portfolio` template from `templates/portfolio`. It needs an API token:
   create one under *Account → Tokens* in the dashboard, or with
   `kubectl -n coder exec deploy/coder -- coder tokens create` right after
   step 3.

   ```sh
   CODER_SESSION_TOKEN=<token> task coder:template-push
   ```

   Edit the template in this repository, not in the dashboard: the next push
   replaces dashboard edits. Workspaces run as pods in the `coder-workspaces`
   namespace and may deploy to `coder-dev`; see the template's README.

5. Open <http://kind-control-plane:30080>, log in and create a workspace from the
   `portfolio` template and pick the repository. The first start pulls a large
   workspace image. To push, run `gh auth login` once in the workspace with a
   personal access token; the login stays on the workspace's state volume.
<!--setup-end-->

## Cluster administration

The [`cluster-admin`](templates/cluster-admin) template runs a browser
workspace with cluster-wide access, read-only by default, for when the own
machine is not at hand. Push it with `TEMPLATE=cluster-admin`; see its README
and [`specs/cluster-admin-workspace.md`](specs/cluster-admin-workspace.md).

## Prerequisites

- `cloudnative-pg` operator (`src/applications/cloudnative-pg`)
