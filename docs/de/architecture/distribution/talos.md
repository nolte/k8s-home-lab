# Talos-basierte Cluster

Die aktuelle Talos-ISO von [siderolabs/talos](https://github.com/siderolabs/talos) herunterladen und daraus den Boot-Stick erstellen.

```sh
dd TBD

sudo dd if=talos-amd64.iso of=/dev/sda1 conv=fsync bs=4M
sudo dd if=talos-amd64.iso of=/dev/sda && sudo syncStep
```

Für das erste Setup wird mit einem kleinen Single-Node-Cluster begonnen.

## Cluster-Konfigurationsdateien generieren

Die Talos-Konfigurationsdateien generieren

```sh
talhelper genconfig
```

```sh
cat ./clusterconfig/talosconfig | gopass insert -f private/network/talos-confgis/smart-home-02

export TALOSCONFIG=$(pwd)/clusterconfig/talosconfig
```

```sh
export CONTROL_PLANE_IP=$(cat talconfig.yaml | yq '.nodes[0].ipAddress')


export TALOS_NODE_CONFIG=$(pwd)/clusterconfig/smart-home-02-k8ssmarthome02.yaml
```


1.  Die erste Konfiguration anwenden

```sh
talosctl apply-config --insecure --nodes $CONTROL_PLANE_IP --file $TALOS_NODE_CONFIG
```
```sh
talosctl -n $CONTROL_PLANE_IP disks --insecure
```

```sh
talosctl -n $CONTROL_PLANE_IP bootstrap
talosctl -n $CONTROL_PLANE_IP --talosconfig ./clusterconfig/talosconfig bootstrap

talosctl -n $CONTROL_PLANE_IP --talosconfig ./clusterconfig/talosconfig apply machineconfig --file ./clusterconfig/-k8ssmarthome01.yaml
```

Die initiale kubeconfig-Datei im lokalen Dateisystem erzeugen.

```sh
talosctl -n $CONTROL_PLANE_IP --talosconfig ./clusterconfig/talosconfig kubeconfig ./clusterconfig/kubeconfig
```

Die generierte Kubeconfig verwenden:

```sh
export KUBECONFIG=$(pwd)/clusterconfig/kubeconfig
```

Anschließend kann der neu laufende Cluster dem CD-Toolset hinzugefügt werden, etwa ArgoCD.

```sh
argocd cluster add admin@ --name talos-smart-home
```
