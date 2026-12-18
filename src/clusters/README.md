# Clusters

<!--intro-start-->
The Cluster structure are the Final configuration from the Seed Job and Required Scripts for handle the Required Infrastructure.

The **Scope**, from this Overlay Layer are Configure Ingress, Service Auth (oidc) and specific Deployments.  

<!--intro-end-->


## Cluster Structure

<!--structure-start-->
```
📁 ...
├─📁 ...
├─📁 clusters               # Structure for Managed Clusters
| ├─📁 cluster 1            # Cluster specific final configuration
| | ├─📁 configuration      # (optional) Scripts for Services and Infrastructure.
| | | ├─📁 tf-...           # (optional) Terraform for Prepare Infrastructure.
| | | └─📁 tf-...           # (optional) Scripts for Services and Infrastructure.
| | ├─📁 argocd             # (optional) Cluster Seed Folder
| | | └─📝 seed.yaml        # (optional) ArgoCD Application for automatic Deployments
| | ├─🎁 patch-XXX.yaml     # (optional) kustomize patch for specific settings
| | ├─🎁 patch-YYY.yaml     # (optional) more patch
| | ├─🎁 patch-cluster-values-N.yaml # (optional) appends values/<app>/N-*/*.yaml to sources[N]
| | ├─📁 values             # (optional) cluster specific Helm values
| | | └─📁 <app name>       # one folder per Application
| | |   └─📁 N-<release>    # one folder per Helm source (index N), files load in lexical order
| | ├─📦 kustomization.yaml # Seed Job Config with all Deployments from the Cluster
| | └─📝 README.md          # Cluster Description  
| └─📁 cluster ...          # ArgoCD manifests, required
└─📝 ...
```
<!--structure-end-->

## Cluster Specific Helm Values

Cluster overrides for Helm charts are plain values files, not JSON patches
on `helm.parameters` or `helm.valuesObject`:

* An application keeps its defaults in `deploy/values/<release>.yaml` and
  loads them through a `ref: values` source on this repository. Defaults do
  not live in `valuesObject` or `parameters`: Argo CD ranks both above
  `valueFiles`, so a cluster file could not override them.
* A cluster puts its values into `values/<app>/<N>-<release>/*.yaml`, where
  `N` is the index of the Helm source in `spec.sources`.
* `patch-cluster-values-N.yaml` appends
  `$values/src/clusters/<cluster>/values/$ARGOCD_APP_NAME/N-*/*.yaml` with
  `ignoreMissingValueFiles: true` to `sources[N]`. Its `target.name` lists
  the applications that use the index.

Helm merges maps but replaces lists, so a list override repeats the whole
list. A values file can not remove a map entry; where a cluster has to drop
one, a JSON patch removes the application's default values file instead
(see `talos-home-lab/patch-external-dns-no-pdns.yaml`).
