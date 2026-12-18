# Infrastruktur-Spezifikation

Dieses Dokument beschreibt die aktuelle physische und virtuelle Infrastruktur des HomeLabs.

## Proxmox-Hosts

| Host | Hardware | Rolle | Hinweise |
|------|----------|------|-------|
| `pve` | GEEKOM GT1 Mega (Intel Core Ultra 9-185H, 32 GB DDR5, 2 TB SSD) | Primärer Proxmox-Node | Hostet die VMs des Produktions-Clusters, läuft dauerhaft |
| `pve-02` | Intel NUC (x86, 8 GB RAM) | Sekundärer Proxmox-Node | Hostet die VMs des Dev-Clusters, optional — läuft nicht dauerhaft |

**Netzwerk-Bridge:** `vmbr0`
**Storage-Backend:** `local-lvm` (LVM-basiert)
**Router:** Fritz!Box unter `192.168.178.1`

## Kubernetes-Cluster

### talos-home-lab (Produktion)

Cluster-Name: `smart-home-02`

| Eigenschaft | Wert |
|----------|-------|
| Talos-Version | v1.9.5 |
| Kubernetes-Version | v1.31.1 |
| Endpoint | 192.168.178.130 |
| Subnetz | 192.168.178.128/28 |
| CNI | Cilium |
| Ingress | Project Contour |
| Load Balancer | MetalLB |
| Scheduling auf Control Planes | aktiviert |

#### Nodes

| Node | Rolle | Proxmox-Host | VM-ID | CPU | RAM | Disk | IP | USB-Geräte |
|------|------|--------------|-------|-----|-----|------|----|-------------|
| ctrl-00 | Control Plane | pve | 800 | 20 Kerne | 24 GB | 40 GB | 192.168.178.130 | SONOFF Zigbee 3.0 USB Dongle Plus V2 (`1a86:55d4`) |

Node-Labels:

- `zigbee.homelab.local/present: true` (ctrl-00)

!!! info "Geplante, aber inaktive Nodes"
    Die Terraform-Konfiguration enthält auskommentierte Definitionen für weitere Nodes:

    - **ctrl-01** (euclid): 4 CPU, 4 GB RAM, VM-ID 801
    - **ctrl-02** (cantor): 4 CPU, 4 GB RAM, VM-ID 802
    - **work-00** (abel): 8 CPU, 4 GB RAM, VM-ID 810 (mit iGPU-Passthrough)

---

### talos-home-lab-dev (Entwicklung)

Cluster-Name: `smart-home-dev`

| Eigenschaft | Wert |
|----------|-------|
| Talos-Version | v1.9.5 |
| Endpoint | dynamisch (aus NetBox) |
| Subnetz | 192.168.178.160/28 |

#### Nodes

| Node | Rolle | Proxmox-Host | VM-ID | CPU | RAM | Disk | Typ |
|------|------|--------------|-------|-----|-----|------|------|
| ctrl-00 | Control Plane | pve-02 | 801 | 2 Kerne | 4 GB | 10 GB | Virtuell |
| node-00 | Worker | - | - | - | - | - | Bare Metal (Raspberry Pi v3) |

---

### Kind-Cluster (lokale Entwicklung)

| Cluster | Zweck |
|---------|---------|
| kind-local-dev | Allgemeine lokale Entwicklung |
| kind-local-llm | Lokales Testen von LLMs |
| kind-local-coder | Coder-Remote-Entwicklungsumgebungen |
| dev-kind-powerdns | PowerDNS-Entwicklung |
| testing-e2e-ingress | E2E-Ingress-Tests |

## Cluster-Deployment — talos-home-lab

Der Produktions-Cluster nutzt einen mehrstufigen Bootstrap-Prozess, der von ArgoCD und Argo Workflows orchestriert wird.

### Bootstrap-Ablauf

Ein Seed-Job (`src/clusters/talos-home-lab/argocd/seed.yaml`) stößt den Workflow `bootstrap-cluster` als PostSync-Hook an. Der Workflow durchläuft 5 aufeinanderfolgende Stufen und wartet jeweils, bis alle Applications synchronisiert und healthy sind, bevor er fortfährt:

| Stufe | Bundle | Applications |
|-------|--------|--------------|
| 0 | `00-bootstrapping-minimal` | argo-cd, argo-workflows, management-workflows, monitoring, argo-events |
| 1 | `05-bootstrapping-ingress` | + project-contour, cert-manager |
| 2 | `10-bootstrapping-utils` | + namespace-configuration-operator, stakater-forecastle, stakater-reloader, tf-operator, external-secrets |
| 3 | `20-baseline-services` | + vault, vault-sidecar-injector, minio |
| 4 | `25-baseline-services` | + keycloak, powerdns, external-dns, velero |

Jede Stufe enthält alle Applications der vorherigen Stufen (kumulative Bundles).

### Cluster-spezifische Applications

Werden parallel zu den Bootstrap-Stufen direkt aus der Cluster-Kustomization ausgerollt:

| Kategorie | Applications |
|----------|--------------|
| Infrastruktur | cert-manager-webhook-duckdns, cert-wildcard, metallb, external-dns, proxmox-csi-plugin |
| Smart Home | pihole, mosquitto, esphome, home-assistant, influxdb, zigbee2mqtt |
| Werkzeuge | grocy, flathunter, kamerplanter |
| Medien | music-assistant |
| AI | ollama |

### Bereitstellung der Services

Alle extern erreichbaren Services werden über HTTPProxy (Project Contour) unter der Domain `just-a-lab.duckdns.org` bereitgestellt:

| Service | FQDN |
|---------|------|
| Home Assistant | `home-assistant.just-a-lab.duckdns.org` |
| ESPHome | `esphome.just-a-lab.duckdns.org` |
| Pi-hole | `pihole.just-a-lab.duckdns.org` |
| Grocy | `grocy.just-a-lab.duckdns.org` |
| Kamerplanter | `kamerplanter.just-a-lab.duckdns.org` |
| Music Assistant | `music.just-a-lab.duckdns.org` |
| Ollama | `ollama.just-a-lab.duckdns.org` |

DNS-Einträge werden von external-dns mit Pi-hole als Provider (API v6) verwaltet.

---

## Standardwerte der VM-Konfiguration

Alle Talos-VMs auf Proxmox teilen diese Standardwerte (definiert im Terraform-Modul `proxmox-talos`):

| Eigenschaft | Wert |
|----------|-------|
| Machine Type | q35 |
| BIOS | seabios |
| SCSI-Hardware | virtio-scsi-single |
| CPU-Typ | host (Passthrough) |
| Disk-Interface | virtio0 |
| Disk-Format | raw |
| Disk-Cache | writethrough |
| Disk Discard | an (TRIM) |
| Netzwerk | virtio auf vmbr0 |
| Installations-Disk (Talos) | /dev/vdb |
| QEMU Guest Agent | aktiviert |

## Talos-Systemerweiterungen

### x86-Nodes (Proxmox-VMs)

- `siderolabs/i915-ucode`
- `siderolabs/intel-ucode`
- `siderolabs/qemu-guest-agent`

### Raspberry-Pi-Nodes

- `siderolabs/util-linux-tools`
- `siderolabs/iscsi-tools`
- Image-Overlay: `siderolabs/sbc-raspberrypi` (rpi_generic)

## DNS-Konfiguration

| Nameserver | Verwendung |
|------------|-------|
| 192.168.178.1 | Lokal (Fritz!Box) |
| 1.1.1.1 | Cloudflare |
| 8.8.8.8 | Google |

## Proxmox-Service-Accounts

| Benutzer | Zweck | Berechtigungen |
|------|---------|------------|
| `root@pam` (Token: tk1) | CI/CD-Automatisierung | Vollzugriff |
| `kubernetes-csi@pve` (Token: csi) | Proxmox CSI Plugin | VM.Audit, VM.Config.Disk, Datastore.Allocate, Datastore.AllocateSpace, Datastore.Audit |

## Terraform-Provider

| Provider | Version | Quelle |
|----------|---------|--------|
| Proxmox | latest | bpg/proxmox |
| Talos | 0.6.1 | siderolabs/talos |
| Kubernetes | 2.31.0 | hashicorp/kubernetes |
| Pass | 1.7.1 | digipost/pass |
| RestAPI | 1.20.0 | Mastercard/restapi |
| NetBox | 3.10.0 | e-breuninger/netbox |
