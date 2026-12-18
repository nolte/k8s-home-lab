# Bundles

<!--intro-start-->
Pre configured Service Combination, used for Boostraping the Clusters and share Service combinations between different infrastructures.
<!--intro-end-->

## Structure

<!--structure-start-->
A bundle is a Kustomize directory that lists ArgoCD `Application` manifests from
`src/applications/<app>/deploy/argocd` (and optionally shared patches from
`src/kustomization-common`). Applying a bundle to the `argocd` namespace makes ArgoCD
deploy every service of the bundle.

There are two kinds of bundles:

- **Bootstrapping bundles** (`NN-<name>`): numbered steps that build a cluster from
  scratch. Each step includes the previous one (`resources: - ../<previous-step>`) and
  adds a few services, so a later step always contains all services of the earlier
  steps. A screenplay rolls these bundles out step by step.
- **Service bundles** (`<name>`): curated service sets without a numeric prefix. The
  clusters in `src/clusters/` combine them.

<!--bundle-table-start-->
| **Bundle**                 | **Builds on**              | **Adds**                                                                                                |
|----------------------------|----------------------------|---------------------------------------------------------------------------------------------------------|
| `bootstrapping-stack`      | –                          | argo-workflows, argo-workflow-global-steps, argo-cd, management-workflows (the screenplay workflows)    |
| `00-bootstrapping-minimal` | `bootstrapping-stack`      | monitoring, argo-events                                                                                 |
| `05-bootstrapping-ingress` | `00-bootstrapping-minimal` | project-contour, cert-manager                                                                           |
| `10-bootstrapping-utils`   | `05-bootstrapping-ingress` | namespace-configuration-operator, stakater-forecastle, stakater-reloader, tf-operator, external-secrets |
| `20-baseline-services`     | `10-bootstrapping-utils`   | vault-sidecar-injector, vault, minio                                                                    |
| `25-baseline-services`     | `20-baseline-services`     | keycloak, powerdns, external-dns, velero                                                                |
| `devops-services`          | –                          | gitea, harbor                                                                                           |
| `smart-home`               | –                          | pihole, mosquitto, esphome, home-assistant, influxdb, zigbee2mqtt                                       |
| `audio-station`            | –                          | mopidy, snapcast-server, snapcast-client, upmpdcli                                                      |
| `light-monitoring`         | –                          | argo-cd, monitoring, fritz-exporter, blackbox-exporter, speedtest-exporter                              |
| `rpi-specific`             | –                          | metallb, ingress-nginx, stakater-reloader, reflector, cert-manager                                      |
| `certificate-duckdns`      | –                          | cert-wildcard, cert-manager-webhook-duckdns                                                             |
| `esb-services`             | –                          | rabbitmq, camel-k                                                                                       |
<!--bundle-table-end-->

!!! warning "Keep bootstrapping bundles cumulative"
    The screenplay switches the source path of the `seed-job` Application from one step to
    the next, and the `seed-job` syncs with `prune: true`. A step that does not include its
    predecessor removes all services of the earlier steps.
<!--structure-end-->

## Screenplay

<!--screenplay-start-->
A **screenplay** is an ordered list of bundle paths, stored as a ConfigMap in the `argocd`
namespace. The Argo Workflow `flow-bump-up-step` walks through this list and moves the
`seed-job` ArgoCD Application from one path to the next. It continues only when every
Application of the current step is `Synced` and `Healthy`. This makes the dependencies
between the bundles explicit: vault and minio run before keycloak is deployed, and the
Terraform configuration hooks of a service finish before the next step starts.

```mermaid
sequenceDiagram
    participant WF as flow-bump-up-step
    participant SJ as seed-job (Application)
    participant CM as Screenplay ConfigMap
    participant APPS as Applications of the step
    WF->>SJ: read annotation de.noltarium.bootstrapping/steps (N)
    WF->>APPS: wait until Synced + Healthy
    WF->>CM: read state.(N+1).path
    alt path exists
        WF->>SJ: set spec.source.path, annotation = N+1
        WF->>SJ: wait until Synced + Healthy
        WF->>APPS: wait until Synced + Healthy
        WF->>WF: call itself for the next step
    else no further path
        WF-->>WF: done
    end
```

### Building blocks

All workflow templates live in
`src/applications/management-workflows/deploy/kustomize/screenplay-base/` and are deployed
by the `management-workflows` Application (part of `bootstrapping-stack`).

| **Part**                        | **Location**                            | **Role**                                                                                                                  |
|---------------------------------|-----------------------------------------|---------------------------------------------------------------------------------------------------------------------------|
| `seed-job` Application          | `src/seed/app-seed-bootstrapping.yaml`  | Starts with `src/bundles/bootstrapping-stack`. Its annotation `de.noltarium.bootstrapping/steps` stores the current step (`-1`: no step yet). |
| Screenplay ConfigMaps           | `screenplay-base/kustomization.yaml`    | One `configMapGenerator` entry per screenplay, keys `state.<n>.path` counted from `0`.                                    |
| `flow-bump-up-step`             | `screenplay-base/flow-bump-up-step.yaml`| Main workflow, parameter `configmapname`. Calls itself recursively until no next step exists.                             |
| `seed-job-get`, `seed-job-wait` | `screenplay-base/`                      | Read the `seed-job` and its child Applications, wait for `Synced` + `Healthy`.                                            |
| `seed-cm-get`                   | `screenplay-base/seed-cm-get.yaml`      | Reads the path of the next step from the screenplay ConfigMap.                                                            |
| `seed-job-patch`                | `screenplay-base/seed-job-patch.yaml`   | Sets the new source path and step number on the `seed-job`.                                                               |
| `synchronization-config`        | ConfigMap, key `workflow: "1"`          | Semaphore: only one screenplay runs at a time, further submissions wait.                                                  |

### Available screenplays

| **ConfigMap**                | **Steps**                                                           | **Task**                                   |
|------------------------------|---------------------------------------------------------------------|--------------------------------------------|
| `screenplay-minimal`         | `00-bootstrapping-minimal`                                          | `task platform:serviceset-minimal`         |
| `screenplay-bootstrap`       | `00` → `05` → `10` → `20` → `25`                                    | `task platform:serviceset-baseline`        |
| `screenplay-devops-services` | `00` → `05` → `10` → `20` → `25` → `src/clusters/dev-kind-powerdns` | `task platform:serviceset-devops-services` |

### Run a screenplay

The cluster needs ArgoCD and the `seed-job`, which brings Argo Workflows and the
screenplay templates:

```sh
task platform:recreate   # new kind cluster with ArgoCD and seed-job
# or, on an existing cluster with ArgoCD:
task platform:seed
```

Then start the screenplay with the matching task, or directly:

```sh
argo submit -n argocd \
  --from workflowtemplate/flow-bump-up-step \
  --parameter configmapname=screenplay-bootstrap

argo watch -n argocd @latest
```

The current step is stored on the `seed-job`:

```sh
kubectl -n argocd get application seed-job \
  -o jsonpath='{.metadata.annotations.de\.noltarium\.bootstrapping/steps} {.spec.source.path}{"\n"}'
```

A screenplay can be started again at any time. It continues at the step stored in the
annotation; steps that are already rolled out are only waited for.

### Add a screenplay or a step

1. Create the bundle. A bootstrapping step must include its predecessor.
2. Add a literal list to `configMapGenerator` in `screenplay-base/kustomization.yaml`, with
   `state.0.path` to `state.<n>.path` without gaps. The walk stops at the first missing
   number.
3. Optional: add a task in `.taskfiles/platform.yml` that calls `serviceset` with
   `SCREEN_PLAY_CONFIGMAP_NAME`.

### Troubleshooting

- **The workflow waits forever on `get-seed-job-sub-synced`.** An Application of the
  current step never becomes `Synced` and `Healthy`, for example a failing service or a
  field the cluster drops (permanent `OutOfSync`). Find it with `argocd --core app list`
  and fix the Application; the workflow continues by itself.
- **`task platform:serviceset-*` hangs on `argocd app wait argocd/management-workflows`.**
  The task waits until the screenplay templates are in sync. Show the drift with
  `argocd --core app diff argocd/management-workflows`.
- **`failed to listen: ... address already in use`** from `argocd --core`: the CLI starts
  a local API server on a random port, which was taken. Run the task again.
- **A second screenplay stays `Pending`.** Expected, the semaphore allows one screenplay at
  a time.
<!--screenplay-end-->
