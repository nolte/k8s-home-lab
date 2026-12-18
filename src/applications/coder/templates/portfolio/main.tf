terraform {
  required_version = ">= 1.9"

  required_providers {
    coder = {
      source  = "coder/coder"
      version = "~> 2.20"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.6"
    }
  }
}

provider "coder" {
}

# The Coder pod's service account; it may manage the `coder-workspaces`
# namespace only.
provider "kubernetes" {
}

locals {
  # Namespaces and the service account come from
  # src/applications/coder/deploy/kustomize/workspaces.
  namespace       = "coder-workspaces"
  dev_namespace   = "coder-dev"
  service_account = "workspace"
  home            = "/home/vscode"
  workspace       = "/workspaces"
  # Second volume for tool state and caches, kept out of /workspaces, which
  # VS Code and Claude Code open in project groups.
  state = "/persist"

  # Portfolio repositories (github.com/nolte/<name>) and the image stack that
  # matches their tooling. Both images ship Node.js LTS.
  # Repositories that belong to a project group are listed only there.
  repos = {
    "blog"                          = "python"
    "cookiecutter-gh-project"       = "python"
    "gh-plumbing"                   = "python"
    "taskfiles"                     = "python"
    "vale-style"                    = "python"
    "workstation"                   = "python"
    "ansible-reachy-mini-bootstrap" = "devops"
    "helm-charts-repo"              = "devops"
    "k8s-home-lab"                  = "devops"
    "terraform-github-bootstrap"    = "devops"
    "vscode-devcontainers"          = "devops"
  }

  # Projects that span several repositories: all of them are cloned side by
  # side into /workspaces, which VS Code and Claude Code open as one folder.
  groups = {
    # Claude Code plugin development: the plugin repositories side by side;
    # nolte-claude-dev brings the authoring and review skills.
    "claude-plugins-all" = {
      stack = "python"
      repos = [
        "claude-android-engineering",
        "claude-goose",
        "claude-home-assistant",
        "claude-job-search",
        "claude-reachy-mini",
        "claude-shared",
      ]
      plugins = [
        "nolte-claude-dev@nolte-shared",
      ]
    }
    "kamerplanter-all" = {
      stack = "python"
      repos = [
        "kamerplanter",
        "kamerplanter-android",
        "kamerplanter-appliance",
        "kamerplanter-goose",
        "kamerplanter-ha",
        "kamerplanter-infrastructure",
      ]
      # kamerplanter-ha is a Home Assistant integration, kamerplanter-goose
      # holds goose recipes.
      plugins = [
        "claude-home-assistant@claude-home-assistant",
        "nolte-goose@nolte-goose",
      ]
    }
  }

  projects = merge(
    { for name, stack in local.repos : name => { stack = stack, repos = [name], plugins = [] } },
    local.groups,
  )

  # Claude Code plugins installed in every workspace, plus the project's own.
  # Marketplaces are public GitHub repositories.
  marketplaces = {
    "nolte-shared"          = "nolte/claude-shared"
    "nolte-goose"           = "nolte/claude-goose"
    "claude-home-assistant" = "nolte/claude-home-assistant"
  }
  portfolio_plugins = [
    "nolte-shared@nolte-shared",
    "nolte-engineering@nolte-shared",
    "nolte-planning@nolte-shared",
  ]

  # Prebuilt images from github.com/nolte/vscode-devcontainers (user vscode,
  # uid 1000). The devops tools live in /home/vscode/.asdf, so the home
  # directory must come from the image and not from a volume.
  images = {
    devops = "ghcr.io/nolte/vscode-devcontainers/devops:latest"
    python = "ghcr.io/nolte/vscode-devcontainers/python:latest"
  }

  project = local.projects[data.coder_parameter.repo.value]
  stack   = data.coder_parameter.stack.value == "auto" ? local.project.stack : data.coder_parameter.stack.value
  workdir = length(local.project.repos) == 1 ? "${local.workspace}/${local.project.repos[0]}" : local.workspace

  plugins             = distinct(concat(local.portfolio_plugins, local.project.plugins))
  plugin_marketplaces = distinct([for plugin in local.plugins : local.marketplaces[split("@", plugin)[1]]])

  labels = {
    "app.kubernetes.io/part-of" = "coder"
    "com.coder.resource"        = "true"
    "com.coder.workspace.id"    = data.coder_workspace.me.id
    "com.coder.workspace.name"  = data.coder_workspace.me.name
    "com.coder.user.id"         = data.coder_workspace_owner.me.id
    "com.coder.user.username"   = data.coder_workspace_owner.me.name
  }
  workspace_labels = merge(local.labels, {
    "app.kubernetes.io/name"     = "coder-workspace"
    "app.kubernetes.io/instance" = "coder-workspace-${data.coder_workspace.me.id}"
  })
}

# Named `repo` for the workspaces created before project groups existed.
data "coder_parameter" "repo" {
  name         = "repo"
  display_name = "Project"
  description  = "Portfolio repository or project group (github.com/nolte/...), cloned into /workspaces"
  icon         = "/icon/git.svg"
  default      = "k8s-home-lab"
  mutable      = false
  order        = 1

  dynamic "option" {
    for_each = local.projects
    content {
      name  = length(option.value.repos) == 1 ? "${option.key} (${option.value.stack})" : "${option.key} (${length(option.value.repos)} repos, ${option.value.stack})"
      value = option.key
    }
  }
}

data "coder_parameter" "stack" {
  name         = "stack"
  display_name = "Image"
  description  = "Workspace image; auto picks the one that matches the repository"
  icon         = "/icon/docker.svg"
  default      = "auto"
  mutable      = true
  order        = 2

  option {
    name  = "auto"
    value = "auto"
  }
  option {
    name  = "devops (kubectl, helm, terraform, ansible, ...)"
    value = "devops"
  }
  option {
    name  = "python (Python 3.14, pre-commit, tox)"
    value = "python"
  }
}

data "coder_parameter" "cpu" {
  name         = "cpu"
  display_name = "CPU"
  description  = "The number of CPU cores"
  default      = "2"
  icon         = "/icon/memory.svg"
  mutable      = true
  order        = 3
  option {
    name  = "2 Cores"
    value = "2"
  }
  option {
    name  = "4 Cores"
    value = "4"
  }
  option {
    name  = "6 Cores"
    value = "6"
  }
  option {
    name  = "8 Cores"
    value = "8"
  }
}

data "coder_parameter" "memory" {
  name         = "memory"
  display_name = "Memory"
  description  = "The amount of memory in GB"
  default      = "4"
  icon         = "/icon/memory.svg"
  mutable      = true
  order        = 4
  option {
    name  = "2 GB"
    value = "2"
  }
  option {
    name  = "4 GB"
    value = "4"
  }
  option {
    name  = "6 GB"
    value = "6"
  }
  option {
    name  = "8 GB"
    value = "8"
  }
}

data "coder_parameter" "disk_size" {
  name         = "disk_size"
  display_name = "Workspace disk size"
  description  = "Size of the persistent volume on /workspaces in GB"
  default      = "10"
  type         = "number"
  icon         = "/emojis/1f4be.png"
  mutable      = false
  order        = 5
  validation {
    min = 1
    max = 99999
  }
}

data "coder_workspace" "me" {}
data "coder_workspace_owner" "me" {}

resource "coder_agent" "main" {
  os   = "linux"
  arch = "amd64"
  dir  = local.workdir

  # The home directory is reset on every start; these move two caches onto
  # the state volume (see README, Storage):
  # - asdf: the image's tools are synced in, versions a repository pins are
  #   installed once with `asdf install` and kept.
  # - VS Code server: downloaded once per VS Code version. No VS Code server
  #   runs yet, so a download lock left from the last run is stale; a stale
  #   lock makes VS Code wait forever on "Downloading VS Code Server".
  startup_script = <<-EOT
    set -eu
    vol=${local.state}

    if [ -d "$HOME/.asdf" ] && [ ! -L "$HOME/.asdf" ]; then
      mkdir -p "$vol/asdf"
      rsync -a --ignore-existing --exclude=/install-locks --exclude=/shims --exclude=/plugins "$HOME/.asdf/" "$vol/asdf/"
      rsync -a "$HOME/.asdf/plugins/" "$vol/asdf/plugins/"
      mv "$HOME/.asdf" "$HOME/.asdf.image"
      ln -s "$vol/asdf" "$HOME/.asdf"
      asdf reshim
    fi

    mkdir -p "$vol/vscode-server"
    if [ -d "$HOME/.vscode-server" ] && [ ! -L "$HOME/.vscode-server" ]; then
      rsync -a --ignore-existing "$HOME/.vscode-server/" "$vol/vscode-server/"
      rm -rf "$HOME/.vscode-server"
    fi
    [ -L "$HOME/.vscode-server" ] || ln -s "$vol/vscode-server" "$HOME/.vscode-server"
    rm -rf "$vol/vscode-server/cli/servers/.locks" "$vol"/vscode-server/cli/servers/*.staging-*

    # kubectl and skaffold use the pod's service account, with coder-dev
    # as the default namespace. tokenFile follows the token's rotation.
    sa=/var/run/secrets/kubernetes.io/serviceaccount
    mkdir -p "$HOME/.kube"
    cat > "$HOME/.kube/config" <<KUBECONFIG
    apiVersion: v1
    kind: Config
    clusters:
      - name: in-cluster
        cluster:
          server: https://kubernetes.default.svc
          certificate-authority: $sa/ca.crt
    users:
      - name: workspace
        user:
          tokenFile: $sa/token
    contexts:
      - name: coder-dev
        context:
          cluster: in-cluster
          user: workspace
          namespace: ${local.dev_namespace}
    current-context: coder-dev
    KUBECONFIG
    chmod 600 "$HOME/.kube/config"

    if ! gh auth status --hostname github.com >/dev/null 2>&1; then
      echo "GitHub not logged in: run 'gh auth login' once with a personal access token to push."
    fi
  EOT

  metadata {
    display_name = "CPU Usage"
    key          = "0_cpu_usage"
    script       = "coder stat cpu"
    interval     = 10
    timeout      = 1
  }

  metadata {
    display_name = "RAM Usage"
    key          = "1_ram_usage"
    script       = "coder stat mem"
    interval     = 10
    timeout      = 1
  }

  metadata {
    display_name = "Workspace Disk"
    key          = "2_workspace_disk"
    script       = "coder stat disk --path ${local.workspace}"
    interval     = 60
    timeout      = 1
  }
}

module "git-clone" {
  for_each = data.coder_workspace.me.start_count == 1 ? toset(local.project.repos) : toset([])
  source   = "registry.coder.com/coder/git-clone/coder"
  version  = "2.0.6"
  agent_id = coder_agent.main.id
  url      = "https://github.com/nolte/${each.key}.git"
  base_dir = local.workspace
}

# Commit identity; defaults to the Coder account, editable per workspace.
module "git-config" {
  count                 = data.coder_workspace.me.start_count
  source                = "registry.coder.com/coder/git-config/coder"
  version               = "1.0.36"
  agent_id              = coder_agent.main.id
  allow_email_change    = true
  coder_parameter_order = 10
}

variable "claude_code_oauth_token" {
  description = "OAuth token passed to Claude Code via the CLAUDE_CODE_OAUTH_TOKEN env var. Generate one with `claude setup-token`."
  type        = string
  default     = ""
  sensitive   = true
}

module "claude-code" {
  count                   = data.coder_workspace.me.start_count
  source                  = "registry.coder.com/coder/claude-code/coder"
  version                 = "5.5.3"
  agent_id                = coder_agent.main.id
  anthropic_api_key       = ""
  claude_code_oauth_token = var.claude_code_oauth_token
  disable_autoupdater     = false
  enable_ai_gateway       = false
  icon                    = "/icon/claude.svg"
  mcp                     = ""
  model                   = ""
  pre_install_script      = null
  workdir                 = local.workdir

  # Plugins land in CLAUDE_CONFIG_DIR on the state volume: installed once, updated
  # on every start. Both commands are idempotent.
  post_install_script = <<-EOT
    #!/bin/bash
    set -uo pipefail
    status=0
    for marketplace in ${join(" ", local.plugin_marketplaces)}; do
      claude plugin marketplace add "$marketplace" || status=1
    done
    claude plugin marketplace update || echo "Marketplace update failed, using the cached catalogs."
    for plugin in ${join(" ", local.plugins)}; do
      claude plugin install "$plugin" --scope user || status=1
      claude plugin update "$plugin" || echo "Update of $plugin failed."
    done
    exit $status
  EOT

  # Both images ship Claude Code (npm feature), so nothing is downloaded on
  # start; the weekly image rebuild keeps it current.
  install_claude_code = false
  claude_binary_path  = "/usr/local/share/nvm/current/bin"
}

resource "kubernetes_persistent_volume_claim_v1" "workspaces" {
  metadata {
    name      = "coder-${data.coder_workspace.me.id}-workspaces"
    namespace = local.namespace
    labels = merge(local.labels, {
      "app.kubernetes.io/name"     = "coder-pvc"
      "app.kubernetes.io/instance" = "coder-pvc-${data.coder_workspace.me.id}"
    })
    annotations = {
      "com.coder.user.email" = data.coder_workspace_owner.me.email
    }
  }
  wait_until_bound = false
  spec {
    access_modes = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = "${data.coder_parameter.disk_size.value}Gi"
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim_v1" "state" {
  metadata {
    name      = "coder-${data.coder_workspace.me.id}-state"
    namespace = local.namespace
    labels = merge(local.labels, {
      "app.kubernetes.io/name"     = "coder-pvc"
      "app.kubernetes.io/instance" = "coder-pvc-${data.coder_workspace.me.id}-state"
    })
    annotations = {
      "com.coder.user.email" = data.coder_workspace_owner.me.email
    }
  }
  wait_until_bound = false
  spec {
    access_modes = ["ReadWriteOnce"]
    resources {
      requests = {
        # asdf tools (~1.3 GB for devops), VS Code servers, Claude Code state.
        storage = "10Gi"
      }
    }
  }
}

resource "kubernetes_deployment_v1" "main" {
  count = data.coder_workspace.me.start_count
  depends_on = [
    kubernetes_persistent_volume_claim_v1.workspaces,
    kubernetes_persistent_volume_claim_v1.state,
  ]
  wait_for_rollout = false
  metadata {
    name      = "coder-${data.coder_workspace.me.id}"
    namespace = local.namespace
    labels    = local.workspace_labels
    annotations = {
      "com.coder.user.email" = data.coder_workspace_owner.me.email
    }
  }

  spec {
    replicas = 1
    selector {
      match_labels = local.workspace_labels
    }
    strategy {
      type = "Recreate"
    }

    template {
      metadata {
        labels = local.workspace_labels
      }
      spec {
        service_account_name = local.service_account
        security_context {
          run_as_user     = 1000
          run_as_group    = 1000
          fs_group        = 1000
          run_as_non_root = true
        }

        container {
          name = "dev"
          # :latest is rebuilt weekly; Always picks up the new build on start.
          image             = local.images[local.stack]
          image_pull_policy = "Always"
          command           = ["sh", "-c", coder_agent.main.init_script]
          env {
            name  = "CODER_AGENT_TOKEN"
            value = coder_agent.main.token
          }
          env {
            name  = "HOME"
            value = local.home
          }
          # Keep Claude Code settings and history on the state volume; the home
          # directory is reset with every restart.
          env {
            name  = "CLAUDE_CONFIG_DIR"
            value = "${local.state}/claude"
          }
          # GitHub login (`gh auth login` with a personal access token) on the state
          # volume, and git uses it for github.com. Set through the
          # environment because ~/.gitconfig is reset with every restart.
          env {
            name  = "GH_CONFIG_DIR"
            value = "${local.state}/gh"
          }
          env {
            name  = "GIT_CONFIG_COUNT"
            value = "1"
          }
          env {
            name  = "GIT_CONFIG_KEY_0"
            value = "credential.https://github.com.helper"
          }
          env {
            name  = "GIT_CONFIG_VALUE_0"
            value = "!gh auth git-credential"
          }
          resources {
            requests = {
              "cpu"    = "250m"
              "memory" = "512Mi"
            }
            limits = {
              "cpu"    = data.coder_parameter.cpu.value
              "memory" = "${data.coder_parameter.memory.value}Gi"
            }
          }
          volume_mount {
            mount_path = local.workspace
            name       = "workspaces"
          }
          volume_mount {
            mount_path = local.state
            name       = "state"
          }
        }

        volume {
          name = "workspaces"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.workspaces.metadata[0].name
          }
        }
        volume {
          name = "state"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.state.metadata[0].name
          }
        }

        affinity {
          # Spread workspace pods across nodes.
          pod_anti_affinity {
            preferred_during_scheduling_ignored_during_execution {
              weight = 1
              pod_affinity_term {
                topology_key = "kubernetes.io/hostname"
                label_selector {
                  match_expressions {
                    key      = "app.kubernetes.io/name"
                    operator = "In"
                    values   = ["coder-workspace"]
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
