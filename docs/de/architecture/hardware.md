# Hardware

Die meisten selbst gehosteten Cluster nutzten [nolte/ansible_playbook-baseline-online-server](https://github.com/nolte/ansible_playbook-baseline-online-server) und
[PyratLabs/ansible-role-k3s](https://github.com/PyratLabs/ansible-role-k3s) für die Basisinstallation. Nicht erforderlich bei Nutzung von `k8s as a Service` oder etwa `kind` bzw.  `talos`.


## RPI (ARMhf)

* https://hub.docker.com/r/mkaczanowski/packer-builder-arm
* [nolte/infra-golden-image](https://github.com/nolte/infra-golden-image), Skripte zum Erstellen bootfähiger SD-Karten für den HomeLab-Cluster.

## Intel NUC (x86)

Alter Intel NUC mit 8 GB RAM.

## Geekom (x86)

Schönes Flaggschiff mit 32 GB DDR5 und reichlich Leistung ;)

## Hetzner Cloud (Public)
