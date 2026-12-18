# cloudnative-pg

<!--description-start-->
[CloudNativePG](https://cloudnative-pg.io/) operator for PostgreSQL. It runs
once per cluster; applications that need a database bring their own
`Cluster` resource and get a dedicated PostgreSQL instance in their namespace.
<!--description-end-->

<!--header-start-->
**Namespace:** `operators`  
**Deployment:** Helm, [cloudnative-pg/cloudnative-pg](https://artifacthub.io/packages/helm/cloudnative-pg/cloudnative-pg)  
**Web:** [cloudnative-pg.io/documentation](https://cloudnative-pg.io/documentation/)  
<!--header-end-->

## Usage

<!--usage-start-->
An application declares a `Cluster` (API group `postgresql.cnpg.io/v1`) next
to its own manifests, usually in `deploy/kustomize/database`. Without a
`secret` in `bootstrap.initdb`, CNPG generates the secret `<cluster>-app` with
the keys `username`, `password` and `uri`, which the application consumes.

```yaml
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: example-postgresql
  namespace: example
spec:
  instances: 1
  bootstrap:
    initdb:
      database: example
      owner: example
  storage:
    size: 2Gi
```

Current users:

| Application | Cluster | Generated secret |
|-------------|---------|------------------|
| [coder](https://github.com/nolte/k8s-home-lab/tree/master/src/applications/coder) | `coder/coder-postgresql` | `coder-postgresql-app` |
| [mastodon](https://github.com/nolte/k8s-home-lab/tree/master/src/applications/mastodon) | `mastodon/mastodon-postgresql` | `mastodon-postgresql-app` |

The operator must be synced before an application's `Cluster`, otherwise the
`postgresql.cnpg.io` CRDs are missing. No backups are configured.
<!--usage-end-->

## Useful commands

<!--commands-start-->
```sh
# all PostgreSQL clusters and their state
kubectl get clusters.postgresql.cnpg.io -A

# psql inside the primary of a cluster (pods are named <cluster>-<n>)
kubectl -n coder exec -it coder-postgresql-1 -- psql -d coder
```
<!--commands-end-->
