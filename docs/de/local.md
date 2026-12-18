# Lokale Umgebung

Die lokale Umgebung dient als temporärer Bootstrapping-/Management-Cluster.

<!--kind-init-start-->

```sh
task \
  platform:recreate
```

<!--kind-init-end-->

Danach steht ein vorkonfiguriertes ArgoCD- und Argo-Workflows-Deployment bereit, mit dem sich verschiedene Service-Sets bzw. Cluster verwalten lassen.

??? abstract "Starter-Sets"

    [Task](https://github.com/go-task/task)-Schritte, um mit einem vorkonfigurierten Service-Set zu starten.

    | **Task-Ziel**                        | **Beschreibung**                                                                                                |
    |--------------------------------------|-----------------------------------------------------------------------------------------------------------------|
    | `platform:serviceset-minimal`       | Erstellt einen minimalen, vorkonfigurierten Cluster mit Monitoring-Komponenten und einigen weiteren Tools.      |
    | `platform:serviceset-devops-station` | Erstellt eine vollständig konfigurierte Entwicklerplattform mit Secret-Management, Container-Registry und vielen weiteren Services. |
    | `platform:serviceset-smart-home`     | Installiert Smart-Home-Komponenten wie Eventbus, Home Assistant, ESPHome und Weiteres.                          |

??? example "Port-Forward starten"
    {%
       include-markdown "../../src/applications/argo-cd/README.md"
       start="<!--port-forward-start-->"
       end="<!--port-forward-end-->"
    %}

    ??? example "ArgoCD-Passwort"
        {%
           include-markdown "../../src/applications/argo-cd/README.md"
           start="<!--admin-password-start-->"
           end="<!--admin-password-end-->"
        %}

    ??? example "ArgoCD-CLI-Login"
        task: `task argocd:login`

        {%
           include-markdown "../../src/applications/argo-cd/README.md"
           start="<!--cli-admin-login-start-->"
           end="<!--cli-admin-login-end-->"
        %}  

??? example "Argo-Workflows-Port-Forward"
    {%
       include-markdown "../../src/applications/argo-workflows/README.md"
       start="<!--port-forward-start-->"
       end="<!--port-forward-end-->"
    %}


??? danger "Cluster löschen"

    task: `task platform:kind:destroy`

    ```sh
    kind delete cluster --name production
    ```

Zum Deployment der verschiedenen Cluster bzw. Service-Sets siehe:

* [RPI HomeLab](./infrastructure/rpi-cluster/index.md) *(RPI-basierter Cluster für Smart Home und weitere nützliche Services.)*
* [Kind DevOps Station](./infrastructure/local-kind-devops-station/installation.md) *(Cluster zum Hosten von Entwicklungs- und Wartungsservices wie Vault, Gitea usw.)*
