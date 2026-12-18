# Kind Quickstart

Einfaches, minimal vorkonfiguriertes Deployment für manuelle Tests.

```sh
task platform:kind:recreate
task platform:k8s:install-argocd
```

Danach ist [ArgoCD](../../services/argocd.md) erreichbar, und das Deployment der Applikationen kann beginnen.
