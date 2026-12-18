# Coder

{%
   include-markdown "../../../src/applications/coder/README.md"
   start="<!--description-start-->"
   end="<!--description-end-->"
%}

---

{%
   include-markdown "../../../src/applications/coder/README.md"
   start="<!--header-start-->"
   end="<!--header-end-->"
%}

---

Workspaces are defined as Terraform templates in this repository and pushed
to Coder; edits in the dashboard are replaced by the next push.

| Template | Purpose | Namespace | Kubernetes rights |
|----------|---------|-----------|-------------------|
| [`portfolio`](https://github.com/nolte/k8s-home-lab/tree/master/src/applications/coder/templates/portfolio) | Development on one portfolio repository or project group | `coder-workspaces` | `edit` in `coder-dev` |
| [`cluster-admin`](https://github.com/nolte/k8s-home-lab/tree/master/src/applications/coder/templates/cluster-admin) | Look after the cluster from any browser | `coder-admin` | cluster-wide read-only, or `cluster-admin` on request |

## Local kind cluster

`task coder:recreate` creates a kind cluster with Argo CD,
CloudNativePG and Coder only. The dashboard is a node port on
<http://kind-control-plane:30080>; the host needs the node name in
`/etc/hosts`:

{%
   include-markdown "../../../src/applications/coder/README.md"
   start="<!--hosts-start-->"
   end="<!--hosts-end-->"
%}

??? example "Setup: cluster, admin account, template, workspace"

    {%
       include-markdown "../../../src/applications/coder/README.md"
       start="<!--setup-start-->"
       end="<!--setup-end-->"
    %}

## Portfolio workspace

{%
   include-markdown "../../../src/applications/coder/templates/portfolio/README.md"
   start="<!--summary-start-->"
   end="<!--summary-end-->"
%}

## Cluster admin workspace

{%
   include-markdown "../../../src/applications/coder/templates/cluster-admin/README.md"
   start="<!--summary-start-->"
   end="<!--summary-end-->"
%}

For the situation when the own machine is not at hand: everything runs in the
browser (code-server and the web terminal), the workspace starts read-only and
stops after one idle hour.

{%
   include-markdown "../../../src/applications/coder/templates/cluster-admin/README.md"
   start="<!--access-start-->"
   end="<!--access-end-->"
%}

??? info "Environment"

    {%
       include-markdown "../../../src/applications/coder/templates/cluster-admin/README.md"
       start="<!--environment-start-->"
       end="<!--environment-end-->"
    %}

??? example "Push the template"

    ```sh
    CODER_SESSION_TOKEN=<token> task coder:template-push TEMPLATE=cluster-admin
    ```

Requirements, design decisions and the results of the kind spike:
[specification](https://github.com/nolte/k8s-home-lab/blob/master/src/applications/coder/specs/cluster-admin-workspace.md).
