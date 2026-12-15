# Local Coder Cluster

Smallest kind setup that runs Coder: plain Argo CD, the `cloudnative-pg`
operator and `coder` (PostgreSQL plus the Coder chart). No seed job, no
screenplay workflow, no ingress controller. The dashboard is exposed on
<http://kind-control-plane:30080> (needs `127.0.0.1 kind-control-plane` in
`/etc/hosts`).

```sh
task platform:recreate-coder
```

Setup steps and access to the dashboard:
[src/applications/coder/README.md](../../applications/coder/README.md).
