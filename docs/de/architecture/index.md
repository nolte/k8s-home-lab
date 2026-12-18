# Struktur

Hier wird die grundlegende Dateistruktur des Projekts beschrieben.

## Projektwurzel

{%
   include-markdown "../../../README.md"
   start="<!--structure-start-->"
   end="<!--structure-end-->"
%}


| **Ordner**                 | **Beschreibung**                                                             |
|----------------------------|------------------------------------------------------------------------------|
| `docs`                     | Ordner für die [mkdocs](https://www.mkdocs.org/)-basierte Dokumentation.      |
| `hack`                     | Nützliche Skripte für das lokale Cluster-Bootstrapping.                      |
| `src/applications`         | Vorkonfigurierte ArgoCD-[Applications](./application-deployment/index.md) für das Deployment verschiedener Arten von Services. |
| `src/bundles`              | Kombiniert verschiedene Sets von Services zu einem "Produkt"; ein [Screenplay](./screenplay/index.md) rollt sie schrittweise aus. |
| `src/clusters`             | Repräsentiert die verschiedenen Cluster mit dem jeweiligen Service-Set.       |
| `src/kustomization-common` | Wiederverwendbare Kustomize-Overlays, etwa für das Namespace-Handling.       |
| `src/terraground-common`   | Gemeinsame Terragrunt-Konfigurationen, etwa für State-Files oder Modulversionen. |
| `src/talos-configs`        | Die Konfigurationen der [Talos](https://www.talos.dev/)-K8S-Cluster.         |

Weitere Informationen finden sich in der `README.md` des jeweiligen Unterordners, etwa [/src/applications](./src/applications/README.md).



## Docs




## Docs mit Docker


```sh
docker run \
    -ti --rm \
    --name mkdocs \
    -p 9000:9000 \
    -e "ADD_MODULES=mkdocs-include-markdown-plugin pymdown-extensions mkdocs-material" \
    -e "LIVE_RELOAD_SUPPORT=true" \
    -e "FAST_MODE=true" \
    -e "DOCS_DIRECTORY=/mydocs" \
    -e "AUTO_UPDATE=true" \
    -e "UPDATE_INTERVAL=1" \
    -e "DEV_ADDR=0.0.0.0:9000" \
    -v $(pwd):/mydocs \
    polinux/mkdocs
```
