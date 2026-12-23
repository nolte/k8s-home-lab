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

# The Coder pod's service account; it may manage the `coder-admin` namespace
# only. It creates no RBAC: service accounts and bindings come from
# src/applications/coder/deploy/kustomize/workspaces (admin-rbac.yaml).
provider "kubernetes" {
}

locals {
  namespace = "coder-admin"
  home      = "/home/vscode"
  workspace = "/workspaces"
  # Tool state and caches, as in the portfolio template.
  state = "/persist"
  # Repositories (github.com/nolte/<name>) cloned side by side into
  # /workspaces, which code-server and Claude Code open as one folder.
  repos = [
    "k8s-home-lab",
    "helm-charts-repo",
  ]

  # Pinned by digest: every start runs the same image, in admin mode with
  # the cluster-admin token. Renovate updates the digest.
  image = "ghcr.io/nolte/vscode-devcontainers/devops:latest@sha256:c277b4c87ad3248a875dcd750f64a20cbd0fabf31d944b83ff3ae83eb80d20fe"

  # access parameter -> service account of the pod (admin-rbac.yaml).
  service_accounts = {
    "read-only" = "cluster-reader"
    "admin"     = "cluster-admin"
  }
  access          = data.coder_parameter.access.value
  service_account = local.service_accounts[local.access]

  # Tools the devops image lacks, installed once with asdf onto the state
  # volume. Remove an entry once the image ships the tool.
  extra_tools = {
    k9s   = "0.60.0"
    stern = "1.35.0"
  }

  # Personal settings (chezmoi source in chezmoi_config, see .chezmoiroot).
  dotfiles = "https://github.com/nolte/workstation.git"

  marketplaces = ["nolte/claude-shared"]
  plugins = [
    "nolte-shared@nolte-shared",
    "nolte-engineering@nolte-shared",
    "nolte-planning@nolte-shared",
  ]

  # Claude Code asks before every command that changes the cluster, also in
  # admin mode. Merged into the user settings on every start. The rules match
  # command prefixes only: `kubectl -n x delete ...` (flags before the verb)
  # or raw API calls are not covered. A convenience gate, not a security
  # boundary; that is the read-only default.
  argocd_mutating = [
    "app sync", "app delete", "app set", "app unset", "app rollback",
    "app terminate-op", "app patch", "app create", "app edit",
  ]
  claude_ask = [
    for cmd in concat([
      "kubectl apply", "kubectl create", "kubectl delete", "kubectl edit",
      "kubectl patch", "kubectl replace", "kubectl scale", "kubectl rollout",
      "kubectl drain", "kubectl cordon", "kubectl uncordon", "kubectl taint",
      "kubectl label", "kubectl annotate", "kubectl set", "kubectl exec",
      "kubectl cp", "kubectl debug", "kubectl run", "kubectl expose",
      "kubectl attach", "kubectl port-forward", "kubectl autoscale",
      "kubectl auth reconcile", "kubectl certificate",
      "helm install", "helm upgrade", "helm uninstall", "helm rollback",
      ],
      # In the workspace argocd only works in core mode (`argocd --core ...`).
      [for c in local.argocd_mutating : "argocd ${c}"],
      [for c in local.argocd_mutating : "argocd --core ${c}"],
    ) : "Bash(${cmd}:*)"
  ]

  labels = {
    "app.kubernetes.io/part-of" = "coder"
    "com.coder.resource"        = "true"
    "com.coder.workspace.id"    = data.coder_workspace.me.id
    "com.coder.workspace.name"  = data.coder_workspace.me.name
    "com.coder.user.id"         = data.coder_workspace_owner.me.id
    "com.coder.user.username"   = data.coder_workspace_owner.me.name
  }
  workspace_labels = merge(local.labels, {
    "app.kubernetes.io/name"     = "coder-admin-workspace"
    "app.kubernetes.io/instance" = "coder-workspace-${data.coder_workspace.me.id}"
  })
}

data "coder_parameter" "access" {
  name         = "access"
  display_name = "Access level"
  description  = "read-only: cluster-wide get/list/watch without secrets and exec. admin: cluster-admin. Changing it restarts the workspace."
  icon         = "/icon/k8s.png"
  default      = "read-only"
  mutable      = true
  order        = 1

  option {
    name  = "read-only (cluster-reader)"
    value = "read-only"
  }
  option {
    name  = "admin (cluster-admin)"
    value = "admin"
  }
}

data "coder_workspace" "me" {}
data "coder_workspace_owner" "me" {}

resource "coder_agent" "main" {
  os   = "linux"
  arch = "amd64"
  dir  = local.workspace

  # Steps that may fail (network, upstream changes) only warn: a shell with
  # the image defaults is better than no workspace.
  startup_script = <<-EOT
    set -eu
    vol=${local.state}

    # asdf and VS Code server on the state volume, as in the portfolio
    # template.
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

    # kubectl, helm, k9s and argocd --core use the pod's service account.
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
      - name: ${local.service_account}
        user:
          tokenFile: $sa/token
    contexts:
      - name: in-cluster
        context:
          cluster: in-cluster
          user: ${local.service_account}
          namespace: argocd
    current-context: in-cluster
    KUBECONFIG
    chmod 600 "$HOME/.kube/config"

    # Dotfiles from the chezmoi repository. Skipped: its run_* scripts and
    # externals (zsh plugins, the taskfile collection), which install what
    # the image already ships; the image's taskfile collection is no git
    # clone, so updating it fails. The image's ~/.tool-versions wins over the
    # workstation's: versions the image does not have would break kubectl,
    # helm and the other asdf tools.
    cp "$HOME/.tool-versions" "$HOME/.tool-versions.image"
    mkdir -p "$HOME/.config/chezmoi"
    # Quoted heredoc: the shell expands nothing. Profile fields are user
    # input, jsonencode makes them valid TOML basic strings.
    cat > "$HOME/.config/chezmoi/chezmoi.toml" <<'CHEZMOI'
    sourceDir = "${local.state}/chezmoi"
    [data]
      git_name = ${jsonencode(data.coder_workspace_owner.me.full_name != "" ? data.coder_workspace_owner.me.full_name : data.coder_workspace_owner.me.name)}
      git_email = ${jsonencode(data.coder_workspace_owner.me.email)}
    CHEZMOI
    (
      if [ -d "$vol/chezmoi/.git" ]; then
        chezmoi git -- pull --ff-only --quiet
      else
        chezmoi init "${local.dotfiles}"
      fi
      chezmoi apply --exclude=scripts,externals --force --no-tty
    ) || echo "chezmoi failed: dotfiles are incomplete, see above."
    cp "$HOME/.tool-versions.image" "$HOME/.tool-versions"

    # Tools the image lacks; installed once, kept on the state volume.
    for tool in ${join(" ", [for name, version in local.extra_tools : "${name}@${version}"])}; do
      name=$${tool%@*} version=$${tool#*@}
      (
        asdf plugin list 2>/dev/null | grep -qx "$name" || asdf plugin add "$name"
        asdf list "$name" 2>/dev/null | grep -q "$version" || asdf install "$name" "$version"
      ) || echo "Installing $name $version failed."
      echo "$name $version" >> "$HOME/.tool-versions"
    done

    # Show the access level in every shell prompt (red in admin mode).
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
      [ -f "$rc" ] || continue
      cat >> "$rc" <<'RC'
    if [ "$CLUSTER_ACCESS" = admin ]; then
      _k8s_tag='\[\e[1;41;97m\] k8s:admin \[\e[0m\] '
    else
      _k8s_tag='\[\e[1;42;30m\] k8s:read-only \[\e[0m\] '
    fi
    if [ -n "$BASH_VERSION" ]; then PS1="$_k8s_tag$PS1"; fi
    if [ -n "$ZSH_VERSION" ]; then PROMPT="[k8s:$CLUSTER_ACCESS] $PROMPT"; fi
    unset _k8s_tag
    RC
    done

    # Claude Code asks before commands that change the cluster.
    claude_settings="${local.state}/claude/settings.json"
    mkdir -p "$(dirname "$claude_settings")"
    [ -s "$claude_settings" ] || echo '{}' > "$claude_settings"
    jq --argjson ask '${jsonencode(local.claude_ask)}' \
      '.permissions.ask = ((.permissions.ask // []) + $ask | unique)' \
      "$claude_settings" > "$claude_settings.tmp" && mv "$claude_settings.tmp" "$claude_settings"

    if ! gh auth status --hostname github.com >/dev/null 2>&1; then
      echo "GitHub not logged in: run 'gh auth login' once with a personal access token to push."
    fi
  EOT

  metadata {
    display_name = "Access level"
    key          = "0_access"
    script       = "echo \"$CLUSTER_ACCESS\""
    interval     = 600
    timeout      = 1
  }

  metadata {
    display_name = "CPU Usage"
    key          = "1_cpu_usage"
    script       = "coder stat cpu"
    interval     = 10
    timeout      = 1
  }

  metadata {
    display_name = "RAM Usage"
    key          = "2_ram_usage"
    script       = "coder stat mem"
    interval     = 10
    timeout      = 1
  }
}

module "git-clone" {
  for_each = data.coder_workspace.me.start_count == 1 ? toset(local.repos) : toset([])
  source   = "registry.coder.com/coder/git-clone/coder"
  version  = "2.0.6"
  agent_id = coder_agent.main.id
  url      = "https://github.com/nolte/${each.key}.git"
  base_dir = local.workspace
}

module "git-config" {
  count                 = data.coder_workspace.me.start_count
  source                = "registry.coder.com/coder/git-config/coder"
  version               = "1.0.36"
  agent_id              = coder_agent.main.id
  allow_email_change    = true
  coder_parameter_order = 10
}

# Browser IDE: works without anything installed on the client. Installed once
# onto the state volume; path-based, so it needs no wildcard DNS.
module "code-server" {
  count          = data.coder_workspace.me.start_count
  source         = "registry.coder.com/coder/code-server/coder"
  version        = "1.6.0"
  agent_id       = coder_agent.main.id
  folder         = local.workspace
  install_prefix = "${local.state}/code-server"
  use_cached     = true
  order          = 1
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
  workdir                 = local.workspace

  post_install_script = <<-EOT
    #!/bin/bash
    set -uo pipefail
    status=0
    for marketplace in ${join(" ", local.marketplaces)}; do
      claude plugin marketplace add "$marketplace" || status=1
    done
    claude plugin marketplace update || echo "Marketplace update failed, using the cached catalogs."
    for plugin in ${join(" ", local.plugins)}; do
      claude plugin install "$plugin" --scope user || status=1
      claude plugin update "$plugin" || echo "Update of $plugin failed."
    done
    exit $status
  EOT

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
  }
  wait_until_bound = false
  spec {
    access_modes = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = "5Gi"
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
  }
  wait_until_bound = false
  spec {
    access_modes = ["ReadWriteOnce"]
    resources {
      requests = {
        # asdf tools (~1.3 GB), code-server, VS Code servers, Claude Code
        # state, chezmoi source.
        storage = "10Gi"
      }
    }
  }
}

# Exists only while the workspace runs, like the Deployment.
resource "kubernetes_secret_v1" "agent_token" {
  count = data.coder_workspace.me.start_count
  metadata {
    name      = "coder-${data.coder_workspace.me.id}-agent-token"
    namespace = local.namespace
    labels    = local.labels
  }
  data = {
    token = coder_agent.main.token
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
      "coder.com/access"     = local.access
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
        # One token per pod: the service account follows the access level.
        service_account_name = local.service_account
        priority_class_name  = "coder-admin"
        security_context {
          run_as_user     = 1000
          run_as_group    = 1000
          fs_group        = 1000
          run_as_non_root = true
        }

        container {
          name              = "dev"
          image             = local.image
          image_pull_policy = "IfNotPresent"
          command           = ["sh", "-c", coder_agent.main.init_script]
          # From a Secret: the Deployment spec is readable for `view`
          # (cluster-reader), secrets are not.
          env {
            name = "CODER_AGENT_TOKEN"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.agent_token[0].metadata[0].name
                key  = "token"
              }
            }
          }
          env {
            name  = "HOME"
            value = local.home
          }
          env {
            name  = "CLUSTER_ACCESS"
            value = local.access
          }
          env {
            name  = "CLAUDE_CONFIG_DIR"
            value = "${local.state}/claude"
          }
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
              "cpu"    = "2"
              "memory" = "4Gi"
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
      }
    }
  }
}
