# Screenplay

Ein Screenplay baut einen Cluster Schritt für Schritt auf: Es rollt eine feste Folge von
[Bundles](#bundles) aus und wartet nach jedem Schritt, bis alle bereitgestellten Dienste
laufen. Maßgeblich ist
[`src/bundles/README.md`](https://github.com/nolte/k8s-home-lab/blob/master/src/bundles/README.md);
diese Seite beschreibt den Mechanismus auf Deutsch.

Ein **Screenplay** ist eine geordnete Liste von Bundle-Pfaden, abgelegt als ConfigMap im
Namespace `argocd`. Der Argo Workflow `flow-bump-up-step` arbeitet diese Liste ab und setzt
die ArgoCD-Application `seed-job` von einem Pfad auf den nächsten. Weiter geht es erst,
wenn jede Application des aktuellen Schritts `Synced` und `Healthy` ist. Damit sind die
Abhängigkeiten zwischen den Bundles festgelegt: Vault und MinIO laufen, bevor Keycloak
ausgerollt wird, und die Terraform-Konfigurations-Hooks eines Dienstes sind fertig, bevor
der nächste Schritt beginnt.

```mermaid
sequenceDiagram
    participant WF as flow-bump-up-step
    participant SJ as seed-job (Application)
    participant CM as Screenplay-ConfigMap
    participant APPS as Applications des Schritts
    WF->>SJ: Annotation de.noltarium.bootstrapping/steps lesen (N)
    WF->>APPS: warten bis Synced + Healthy
    WF->>CM: state.(N+1).path lesen
    alt Pfad vorhanden
        WF->>SJ: spec.source.path setzen, Annotation = N+1
        WF->>SJ: warten bis Synced + Healthy
        WF->>APPS: warten bis Synced + Healthy
        WF->>WF: sich selbst für den nächsten Schritt aufrufen
    else kein weiterer Pfad
        WF-->>WF: fertig
    end
```

## Bausteine

Alle Workflow-Templates liegen unter
`src/applications/management-workflows/deploy/kustomize/screenplay-base/` und werden von
der Application `management-workflows` ausgerollt (Teil von `bootstrapping-stack`).

| **Baustein**                    | **Ort**                                  | **Aufgabe**                                                                                                                      |
|---------------------------------|------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------|
| Application `seed-job`          | `src/seed/app-seed-bootstrapping.yaml`   | Startet mit `src/bundles/bootstrapping-stack`. Die Annotation `de.noltarium.bootstrapping/steps` speichert den aktuellen Schritt (`-1`: noch kein Schritt). |
| Screenplay-ConfigMaps           | `screenplay-base/kustomization.yaml`     | Ein `configMapGenerator`-Eintrag pro Screenplay, Schlüssel `state.<n>.path`, gezählt ab `0`.                                     |
| `flow-bump-up-step`             | `screenplay-base/flow-bump-up-step.yaml` | Haupt-Workflow mit Parameter `configmapname`. Ruft sich rekursiv auf, bis es keinen nächsten Schritt mehr gibt.                  |
| `seed-job-get`, `seed-job-wait` | `screenplay-base/`                       | Lesen den `seed-job` und seine Kind-Applications, warten auf `Synced` + `Healthy`.                                               |
| `seed-cm-get`                   | `screenplay-base/seed-cm-get.yaml`       | Liest den Pfad des nächsten Schritts aus der Screenplay-ConfigMap.                                                               |
| `seed-job-patch`                | `screenplay-base/seed-job-patch.yaml`    | Setzt den neuen Quellpfad und die Schrittnummer am `seed-job`.                                                                   |
| `synchronization-config`        | ConfigMap, Schlüssel `workflow: "1"`     | Semaphore: Es läuft immer nur ein Screenplay, weitere warten.                                                                    |

## Vorhandene Screenplays

| **ConfigMap**                | **Schritte**                                                        | **Task**                                   |
|------------------------------|---------------------------------------------------------------------|--------------------------------------------|
| `screenplay-minimal`         | `00-bootstrapping-minimal`                                          | `task platform:serviceset-minimal`         |
| `screenplay-bootstrap`       | `00` → `05` → `10` → `20` → `25`                                    | `task platform:serviceset-baseline`        |
| `screenplay-devops-services` | `00` → `05` → `10` → `20` → `25` → `src/clusters/dev-kind-powerdns` | `task platform:serviceset-devops-services` |

## Screenplay ausführen

Der Cluster braucht ArgoCD und den `seed-job`, der Argo Workflows und die
Screenplay-Templates mitbringt:

```sh
task platform:recreate   # neuer Kind-Cluster mit ArgoCD und seed-job
# oder auf einem bestehenden Cluster mit ArgoCD:
task platform:seed
```

Danach das Screenplay über den passenden Task starten oder direkt:

```sh
argo submit -n argocd \
  --from workflowtemplate/flow-bump-up-step \
  --parameter configmapname=screenplay-bootstrap

argo watch -n argocd @latest
```

Der aktuelle Schritt steht am `seed-job`:

```sh
kubectl -n argocd get application seed-job \
  -o jsonpath='{.metadata.annotations.de\.noltarium\.bootstrapping/steps} {.spec.source.path}{"\n"}'
```

Ein Screenplay lässt sich jederzeit erneut starten. Es macht bei dem Schritt aus der
Annotation weiter; bereits ausgerollte Schritte werden nur noch abgewartet.

## Screenplay oder Schritt ergänzen

1. Das Bundle anlegen. Ein Bootstrapping-Schritt muss seinen Vorgänger einbinden.
2. In `screenplay-base/kustomization.yaml` unter `configMapGenerator` eine Literal-Liste
   mit `state.0.path` bis `state.<n>.path` ohne Lücken ergänzen. Der Ablauf endet bei der
   ersten fehlenden Nummer.
3. Optional: In `.taskfiles/platform.yml` einen Task anlegen, der `serviceset` mit
   `SCREEN_PLAY_CONFIGMAP_NAME` aufruft.

## Fehlersuche

- **Der Workflow wartet endlos bei `get-seed-job-sub-synced`.** Eine Application des
  aktuellen Schritts wird nie `Synced` und `Healthy`, etwa ein fehlerhafter Dienst oder ein
  Feld, das der Cluster verwirft (dauerhaft `OutOfSync`). Mit `argocd --core app list` die
  Application finden und korrigieren; der Workflow läuft dann von selbst weiter.
- **`task platform:serviceset-*` hängt bei `argocd app wait argocd/management-workflows`.**
  Der Task wartet, bis die Screenplay-Templates synchron sind. Die Abweichung zeigt
  `argocd --core app diff argocd/management-workflows`.
- **`failed to listen: ... address already in use`** von `argocd --core`: Die CLI startet
  einen lokalen API-Server auf einem zufälligen Port, der belegt war. Den Task erneut
  ausführen.
- **Ein zweites Screenplay bleibt `Pending`.** Gewollt, die Semaphore lässt nur ein
  Screenplay gleichzeitig zu.

## Bundles

Ein Bundle ist ein Kustomize-Verzeichnis, das ArgoCD-`Application`-Manifeste aus
`src/applications/<app>/deploy/argocd` auflistet (optional mit gemeinsamen Patches aus
`src/kustomization-common`). Wird ein Bundle im Namespace `argocd` angewendet, rollt ArgoCD
alle Dienste des Bundles aus.

Es gibt zwei Arten:

- **Bootstrapping-Bundles** (`NN-<name>`): nummerierte Schritte, die einen Cluster von Grund
  auf aufbauen. Jeder Schritt bindet den vorherigen ein (`resources: - ../<vorheriger-schritt>`)
  und ergänzt einige Dienste. Ein späterer Schritt enthält also immer alle Dienste der
  früheren. Ein Screenplay rollt diese Bundles nacheinander aus.
- **Service-Bundles** (`<name>`): zusammengestellte Dienst-Sets ohne Nummer. Die Cluster in
  `src/clusters/` kombinieren sie.

{%
   include-markdown "../../../../src/bundles/README.md"
   start="<!--bundle-table-start-->"
   end="<!--bundle-table-end-->"
%}

!!! warning "Bootstrapping-Bundles müssen kumulativ bleiben"
    Das Screenplay setzt den Quellpfad der Application `seed-job` von Schritt zu Schritt
    um, und der `seed-job` synchronisiert mit `prune: true`. Ein Schritt, der seinen
    Vorgänger nicht einbindet, entfernt alle Dienste der früheren Schritte.
