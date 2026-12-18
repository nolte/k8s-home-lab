# tofu/talos/talos-config.tf
resource "talos_machine_secrets" "this" {
  talos_version = var.cluster.talos_version
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster.name
  client_configuration = talos_machine_secrets.this.client_configuration
  nodes                = [for k, v in var.nodes :  replace(local.allIps[k].ip_address, "/24", "")]
  endpoints            = [for k, v in var.nodes :  replace(local.allIps[k].ip_address, "/24", "") if v.machine_type == "controlplane"]
}

data "helm_template" "argocd" {
  name             = "argocd"
  kube_version     = "1.31.1"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  # renovate: datasource=helm depName=argo-cd registryUrl=https://argoproj.github.io/argo-helm
  version          = "10.20.12"
  namespace        = "argocd"
  validate         = false
  create_namespace = true

  values = [
  ]
}

locals {
  cluster_endpoint = replace(local.allIps[var.cluster.endpoint].ip_address, "/24", "")
}

data "talos_machine_configuration" "this" {
  for_each         = var.nodes
  cluster_name     = var.cluster.name
  cluster_endpoint = "https://${local.cluster_endpoint}:6443"
  talos_version    = var.cluster.talos_version
  machine_type     = each.value.machine_type
  machine_secrets  = talos_machine_secrets.this.machine_secrets
  config_patches = each.value.machine_type == "controlplane" ? [
    templatefile("${path.module}/machine-config/control-plane.yaml.tftpl", {
      hostname             = each.key
      node_name            = each.value.host_node
      additionalNodeLabels = each.value.additionalNodeLabels
      cluster_name         = var.cluster.proxmox_cluster
      install_disk         = "/dev/vdb"
      argocd_install       = data.helm_template.argocd.manifest
    })
    ] : [
    templatefile("${path.module}/machine-config/worker.yaml.tftpl", {
      hostname     = each.key
      node_name    = each.value.host_node
      cluster_name = var.cluster.proxmox_cluster
      install_disk = "/dev/vdb"
  })]
}

resource "talos_machine_configuration_apply" "this" {
  # depends_on = [proxmox_virtual_environment_vm.this]
  for_each                    = toset(local.vmnodes)
  node                        = replace(local.allIps[each.key].ip_address, "/24", "")
  client_configuration        = talos_machine_secrets.this.client_configuration
  machine_configuration_input = data.talos_machine_configuration.this[each.key].machine_configuration

  config_patches = [
    yamlencode({
      machine = {
        install = {
          disk = "/dev/vdb"
        }
      }
    })
  ]

  lifecycle {
    # re-run config apply if vm changes
    replace_triggered_by = [proxmox_virtual_environment_vm.this[each.key]]
  }
}

resource "talos_machine_bootstrap" "this" {
  depends_on           = [talos_machine_configuration_apply.this]
  node                 = [for k, v in var.nodes : replace(local.allIps[k].ip_address, "/24", "") if v.machine_type == "controlplane"][0]
  endpoint             = local.cluster_endpoint
  client_configuration = talos_machine_secrets.this.client_configuration
}

data "talos_cluster_health" "this" {
  depends_on = [
    talos_machine_configuration_apply.this,
    talos_machine_bootstrap.this
  ]
  client_configuration = data.talos_client_configuration.this.client_configuration
  control_plane_nodes  = [for k, v in var.nodes : replace(local.allIps[k].ip_address, "/24", "") if v.machine_type == "controlplane"]
  worker_nodes         = [for k, v in var.nodes : replace(local.allIps[k].ip_address, "/24", "") if v.machine_type == "worker"]
  endpoints            = data.talos_client_configuration.this.endpoints
  timeouts = {
    read = "10m"
  }
}

data "talos_cluster_kubeconfig" "this" {
  depends_on = [
    talos_machine_bootstrap.this,
    data.talos_cluster_health.this
  ]
  node                 = [for k, v in var.nodes : replace(local.allIps[k].ip_address, "/24", "") if v.machine_type == "controlplane"][0]
  endpoint             = local.cluster_endpoint
  client_configuration = talos_machine_secrets.this.client_configuration
  timeouts = {
    read = "1m"
  }
}
