# Proxmox

Proxmox ist eine leistungsfähige und vielseitige Virtualisierungsplattform, die sich gut für HomeLabs eignet. Durch die Integration mit Terraform lässt sich die Verwaltung der Infrastruktur weiter vereinfachen, und es können Best Practices für Infrastructure as Code übernommen werden.

## Installation

1. Boot-Medium erstellen

https://enterprise.proxmox.com/iso/proxmox-ve_8.3-1.iso
```sh
sudo dd if=/home/nolte/Downloads/proxmox-ve_8.3-1.iso of=/dev/sdc
sudo dd bs=1M conv=fdatasync if=/home/nolte/Downloads/proxmox-ve_8.3-1.iso of=/dev/sdc

sync
```

## Konfiguration

### USB-Gerät


```
qm set 800 -usb0 host=1a86:55d4

```
