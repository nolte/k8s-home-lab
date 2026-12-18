# Applications

<!--intro-start-->
This directory contains every application and service deployed in the homelab, together with its configuration.
<!--intro-end-->

## Application Structure

<!--structure-description-start-->
All applications follow one reusable folder layout, so different kinds of services can be handled with the same tooling.
<!--structure-description-end-->

<!--structure-start-->
```text
📁 [application]                # All sources required for one application
├─📁 configuration              # (optional) Post-deployment configuration, mostly Terraform/Terragrunt
│ ├─📁 baseline                 # Base configuration of the application
│ ├─📁 modules                  # (optional) Application-specific Terraform modules
│ └─📁 ...                      # (optional) Additional configuration stacks, e.g. fineconf
├─📁 deploy                     # Kubernetes manifests
│ ├─📁 argocd                   # ArgoCD Application(s) that deploy the application to a cluster
│ │ ├─📝 application*.yaml      # One or more ArgoCD Application manifests
│ │ └─📦 kustomization.yaml     #
│ ├─📁 kustomize                # (optional) Application-specific manifests
│ │ ├─📦 kustomization.yaml     #
│ │ └─📝 ...                    #
│ └─📁 chart                    # (optional) Local wrapper Helm chart
│   └─📝 Chart.yaml             #
├─📁 workflows                  # (optional) Argo WorkflowTemplates for operating the application
├─📁 image                      # (optional) Sources for building a custom container image
│ └─📝 Dockerfile               #
├─📁 scripts                    # (optional) Helper scripts
├─📝 Taskfile.yml               # (optional) Application-specific tasks, included as `<application>:`
└─📝 README.md                  # Application-specific documentation (required, see below)
```

| **Folder**                | **Description**                                                                                                                                                                                            |
|---------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `configuration`           | Scripts that configure and bootstrap the service after deployment, mostly Terraform/Terragrunt stacks executed as post-deployment hooks with [Argo Workflows](https://argoproj.github.io/argo-workflows/). |
| `configuration/baseline`  | The base configuration every installation of the application gets.                                                                                                                                       |
| `configuration/modules`   | Terraform modules used only by this application.                                                                                                                                                           |
| `deploy`                  | Everything needed to deploy the application to a cluster.                                                                                                                                                  |
| `deploy/argocd`           | A [Kustomize](https://github.com/kubernetes-sigs/kustomize) project with the ArgoCD Application manifests (`application.yaml`, or `application-<part>.yaml` when the app is split into several parts).      |
| `deploy/kustomize`        | Additional manifests that the upstream Helm chart does not provide, referenced by an ArgoCD Application.                                                                                                   |
| `deploy/chart`            | A local wrapper Helm chart, used when the upstream chart needs dependencies or extra templates.                                                                                                            |
| `workflows`               | [Argo WorkflowTemplates](https://argoproj.github.io/argo-workflows/workflow-templates/) for recurring operational tasks of the application, e.g. firmware builds or ArgoCD application management.         |
| `image`                   | A `Dockerfile` and related sources for building a custom container image.                                                                                                                                  |
| `scripts`                 | Helper scripts used by the application or its configuration.                                                                                                                                               |
| `Taskfile.yml`            | [Task](https://taskfile.dev/) targets for this application (e.g. a dedicated kind cluster, template uploads), included in the root `Taskfile.yml` under the application name.                       |
| `README.md`               | The application-specific documentation.                                                                                                                                                                    |
<!--structure-end-->

## README Structure

<!--readme-structure-start-->
Every application has a `README.md` that starts with the same minimal block. The documentation under `docs/` includes the `description` and `header` parts via `include-markdown`, so keep the markers.

```markdown
# <Application Name>

<!--description-start-->
One or two sentences on what the application is and why it runs in the homelab.
<!--description-end-->

<!--header-start-->
**Namespace:** `<namespace>`  
**Deployment:** <how it is deployed: Helm chart, Kustomize, image>  
**Web:** [<upstream project>](<url>)  
<!--header-end-->
```

`**Namespace:**` is optional; further header lines (e.g. `**Terraform Provider:**`) and sections such as access, secrets or useful commands follow after the block.
<!--readme-structure-end-->
