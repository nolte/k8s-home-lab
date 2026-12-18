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

Workspaces sind als Terraform-Templates in diesem Repository definiert und werden
zu Coder gepusht; Änderungen im Dashboard werden beim nächsten Push überschrieben.

| Template | Zweck | Namespace | Kubernetes-Rechte |
|----------|---------|-----------|-------------------|
| [`portfolio`](https://github.com/nolte/k8s-home-lab/tree/master/src/applications/coder/templates/portfolio) | Entwicklung an einem Portfolio-Repository oder einer Projektgruppe | `coder-workspaces` | `edit` in `coder-dev` |
| [`cluster-admin`](https://github.com/nolte/k8s-home-lab/tree/master/src/applications/coder/templates/cluster-admin) | Betreuung des Clusters aus einem beliebigen Browser | `coder-admin` | clusterweit nur lesend oder auf Anfrage `cluster-admin` |

## Lokaler kind-Cluster

`task coder:recreate` erstellt einen kind-Cluster, der nur Argo CD,
CloudNativePG und Coder enthält. Das Dashboard ist als NodePort unter
<http://kind-control-plane:30080> erreichbar; der Host benötigt dafür den Node-Namen in
`/etc/hosts`:

{%
   include-markdown "../../../src/applications/coder/README.md"
   start="<!--hosts-start-->"
   end="<!--hosts-end-->"
%}

??? example "Einrichtung: Cluster, Admin-Konto, Template, Workspace"

    {%
       include-markdown "../../../src/applications/coder/README.md"
       start="<!--setup-start-->"
       end="<!--setup-end-->"
    %}

## Portfolio-Workspace

{%
   include-markdown "../../../src/applications/coder/templates/portfolio/README.md"
   start="<!--summary-start-->"
   end="<!--summary-end-->"
%}

## Cluster-Admin-Workspace

{%
   include-markdown "../../../src/applications/coder/templates/cluster-admin/README.md"
   start="<!--summary-start-->"
   end="<!--summary-end-->"
%}

Für den Fall, dass der eigene Rechner nicht zur Hand ist: Alles läuft im
Browser (code-server und das Web-Terminal), der Workspace startet nur lesend und
stoppt nach einer Stunde Inaktivität.

{%
   include-markdown "../../../src/applications/coder/templates/cluster-admin/README.md"
   start="<!--access-start-->"
   end="<!--access-end-->"
%}

??? info "Umgebung"

    {%
       include-markdown "../../../src/applications/coder/templates/cluster-admin/README.md"
       start="<!--environment-start-->"
       end="<!--environment-end-->"
    %}

??? example "Template pushen"

    ```sh
    CODER_SESSION_TOKEN=<token> task coder:template-push TEMPLATE=cluster-admin
    ```

Anforderungen, Designentscheidungen und die Ergebnisse des kind-Spikes:
[Spezifikation](https://github.com/nolte/k8s-home-lab/blob/master/src/applications/coder/specs/cluster-admin-workspace.md).
