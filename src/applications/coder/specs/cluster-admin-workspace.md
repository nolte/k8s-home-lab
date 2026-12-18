# Spec: `cluster-admin` workspace template

Status: spike on kind · 2026-12-17

## 1. Context

The `portfolio` template ([`../templates/portfolio`](../templates/portfolio)) gives each workspace
the `edit` role in `coder-dev` and nothing else. That is right for development,
but useless for looking after the cluster itself.

This template covers a different situation: the operator is away from their
own machine (borrowed laptop, tablet, a colleague's PC) and wants to check or
fix something in the cluster. They open Coder in a browser and expect the
environment they know from their workstation: the same tools, aliases, shell
history, Claude Code with the portfolio plugins, and checkouts of
`k8s-home-lab` and `helm-charts-repo`.

Two properties set it apart from `portfolio`:

- **Cluster-wide rights.** The workspace can read, and on request change,
  everything in the cluster it runs in.
- **Untrusted client.** The device in front of the operator is not theirs.
  Nothing may need to be installed on it, and nothing may stay on it.

## 2. Goals

- G1: From a browser, reach a ready shell with cluster-wide access in under
  two minutes (warm image).
- G2: Same tooling and personal settings as the `devops` dev container on the
  workstation.
- G3: Read-only by default; write access is a deliberate, visible step.
- G4: Short-lived: the workspace stops itself and leaves no long-lived
  credentials behind, neither on the client nor in Coder.
- G5: Defined entirely in this repository (GitOps for RBAC, template pushed
  from Git), like the rest of Coder.

## 3. Non-goals

- Reaching Coder from outside the home network. The technical spike runs on
  the kind cluster with its node port (`src/clusters/kind-local-coder`);
  external access comes later (Q1).
- Administering clusters other than the one Coder runs in (see Q4).
- Talos/node-level operations (`talosctl`), Proxmox, or hardware access.
- Disaster recovery when Coder, its database, or the API server is down. The
  workspace depends on all three; break-glass for that case stays with
  `talosctl` and the admin kubeconfig on the workstation.
- Development work: that stays in `portfolio`.
- Multi-user operation. The template assumes a single operator (see R1).

## 4. Usage scenarios

| # | Scenario | Access level |
|---|----------|--------------|
| S1 | Check why an Argo CD application is degraded, read events and logs | read-only |
| S2 | Look at node pressure, PVC usage, failing pods across namespaces | read-only |
| S3 | Restart a deployment, delete a stuck pod, trigger an Argo CD sync | admin |
| S4 | Fix a manifest in `k8s-home-lab`, push, let Argo CD reconcile | read-only + GitHub |
| S5 | Ask Claude Code to analyse a problem across namespaces | read-only |

S4 is the preferred way to change state; S3 is for operations GitOps cannot
express (restart, delete, sync).

## 5. Requirements

MUST / SHOULD / MAY as in RFC 2119.

### 5.1 Access and client

| ID | Requirement |
|----|-------------|
| A1 | MUST work in a plain browser: IDE (code-server or VS Code Web) and Coder's web terminal. No Coder CLI, SSH, or VS Code desktop on the client. |
| A2 | MUST NOT offer a download of a kubeconfig, token or other credential through a workspace app. |
| A3 | Coder password login with a short session (A4) is enough for the spike. OIDC through Keycloak with MFA follows later (Q2) and is required before external access (Q1). |
| A4 | Coder browser sessions SHOULD expire after at most 8 hours (`CODER_SESSION_DURATION`). |

### 5.2 Kubernetes permissions

| ID | Requirement |
|----|-------------|
| K1 | Workspace pods MUST run in their own namespace `coder-admin`, separate from `coder-workspaces`. |
| K2 | Two service accounts in `coder-admin`: `cluster-reader` and `cluster-admin`. |
| K3 | `cluster-reader` MUST be able to get/list/watch every resource needed for S1, S2, S5 cluster-wide, including nodes, PVs, storage classes, CRDs and custom resources, events, `pods/log`, and metrics. It MUST NOT read `secrets`. It MUST NOT have `pods/exec`, `pods/attach`, `pods/portforward` or any write verb (see 6.3). |
| K4 | `cluster-admin` MUST be bound to the built-in `cluster-admin` ClusterRole. |
| K5 | The access level MUST be a mutable workspace parameter (`read-only` default, `admin`). Changing it restarts the workspace with the other service account. The token of the account not chosen MUST NOT be present in the pod. |
| K6 | Bindings, namespace and service accounts MUST come from `deploy/kustomize/workspaces` via Argo CD, not from the template. The template MUST NOT create RBAC objects. |
| K7 | The `kubectl` prompt and the IDE status MUST show the current access level, so an admin session is never mistaken for a read-only one. |

### 5.3 Environment ("gewohnte Umgebung")

| ID | Requirement |
|----|-------------|
| E1 | MUST use the `devops` image from nolte/vscode-devcontainers (same as the workstation dev container). |
| E2 | MUST provide `kubectl`, `helm`, `kustomize`, `kubectx`/`kubens`, `argocd`, `k9s`, `stern`, `jq`, `yq`, `vault`, `gh`, `chezmoi`, Task and Claude Code. Missing tools (`k9s`, `stern`, probably `chezmoi`) SHOULD be added to the `devops` image, not installed at workspace start. |
| E3 | `~/.kube/config` MUST be generated at start with one context `in-cluster` pointing to the API server through the pod's token file (as in `portfolio`), default namespace `argocd`. |
| E4 | `argocd` MUST work without a separate Argo CD login, using core mode (`argocd --core`, through the kubeconfig). In read-only mode this may depend on reading secrets in `argocd` (Q8). |
| E5 | `github.com/nolte/k8s-home-lab` and `github.com/nolte/helm-charts-repo` MUST be cloned side by side into `/workspaces/<name>`; `/workspaces` is the IDE's folder. |
| E6 | Personal settings MUST come from the chezmoi repository [nolte/workstation](https://github.com/nolte/workstation) (source in `chezmoi_config`, set by `.chezmoiroot`), applied on every start, see 6.5. |
| E7 | Shell history, Claude Code config (`CLAUDE_CONFIG_DIR`), `gh` login, asdf and IDE server MUST persist on a state volume, as in `portfolio`. |
| E8 | Claude Code MUST be installed with the portfolio plugins. Its permission settings SHOULD require confirmation for mutating `kubectl`, `helm` and `argocd` commands even in admin mode. |

### 5.4 Lifecycle

| ID | Requirement |
|----|-------------|
| L1 | Default autostop (TTL) MUST be 1 hour, extended by activity. |
| L2 | The template MUST NOT enable autostart. Coder OSS cannot forbid users to set it on their workspace (`--allow-user-autostart=false` needs Premium); a new workspace has none. |
| L3 | A stopped workspace MUST keep its volumes; deleting it removes them. |
| L4 | The workspace pod SHOULD get a `priorityClassName` above normal workloads, so it schedules when the cluster is under pressure. |
| L5 | Resources: request 250m / 512Mi, limit 2 CPU / 4 Gi, fixed (no CPU/memory parameters). |

### 5.5 Traceability

| ID | Requirement |
|----|-------------|
| T1 | The `cluster-admin` service account MUST be used only by this template, so that changes in admin mode are attributable to `system:serviceaccount:coder-admin:cluster-admin` once a Kubernetes audit log exists (not in scope now, Q5). |
| T2 | Workspace start and stop with the chosen access level SHOULD be visible in Coder's build log (parameter values are part of each build). |

## 6. Design

### 6.1 Overview

```mermaid
flowchart LR
  Browser["Browser<br/>(foreign device)"] -->|OIDC + MFA| Coder
  Coder -->|"terraform: PVCs, Deployment"| NS["namespace coder-admin"]
  NS --> Pod["workspace pod<br/>image devops"]
  Pod -->|"SA cluster-reader (default)<br/>or cluster-admin"| API["kube-apiserver"]
  Pod -->|git push| GitHub
  GitHub -->|reconcile| ArgoCD["Argo CD"] --> API
```

### 6.2 Files

```text
src/applications/coder/
├── specs/
│   └── cluster-admin-workspace.md         # this file
├── deploy/argocd/application.yaml        # + coder-admin in workspaceNamespaces
├── deploy/kustomize/workspaces/
│   ├── namespaces.yaml                    # + coder-admin
│   └── admin-rbac.yaml                    # new: SAs, ClusterRole, bindings, PriorityClass
└── templates/cluster-admin/
    ├── README.md                          # usage, like portfolio/README.md
    └── main.tf
```

`task coder:template-push` pushes both templates.

### 6.3 RBAC (`admin-rbac.yaml`)

- `ServiceAccount cluster-reader` and `ServiceAccount cluster-admin` in
  `coder-admin`.
- `ClusterRoleBinding coder-cluster-reader-view` → built-in `view` role for
  `cluster-reader`. Bound as is, not copied: `view` follows Kubernetes
  upgrades and the operator roles labelled
  `rbac.authorization.k8s.io/aggregate-to-view`.
- `ClusterRole coder-cluster-reader`: get/list/watch on what `view` leaves
  out: `nodes`, `persistentvolumes`, `storageclasses`,
  `customresourcedefinitions`, `apiservices`, `clusterroles`,
  `clusterrolebindings`, `priorityclasses`, `ingressclasses`,
  `metrics.k8s.io/*`, and the custom resource groups that no operator
  aggregates into `view`. Bound by `ClusterRoleBinding coder-cluster-reader`.
- No wildcards (`*` groups or resources): they would include `secrets`, so
  every group is listed explicitly.
- The custom resource groups are not fixed in this spec. Before
  implementation, take them from the target cluster:

  ```sh
  kubectl api-resources --verbs=list -o name | grep '\.'
  # which of them view already covers:
  kubectl auth can-i list <resource> -A \
    --as=system:serviceaccount:coder-admin:cluster-reader
  ```

  Expected at least `argoproj.io`, `postgresql.cnpg.io`, `cert-manager.io`.
  A new operator stays invisible in read-only mode until its group is added
  (or its chart ships an `aggregate-to-view` role); the manifest says so in a
  comment.
- `pods/exec`, `pods/attach` and `pods/portforward` are left out on purpose:
  `exec` reads every secret mounted into a pod, which would undo K3.
  Debugging with a shell in a pod needs admin mode.
- `ClusterRoleBinding coder-cluster-admin` → `cluster-admin` (built-in role).
- `PriorityClass coder-admin` (value above the default, below
  `system-cluster-critical`).

The Coder service account gets the usual workspace Role in `coder-admin`
through the chart's `coder.serviceAccount.workspaceNamespaces`. It needs no
cluster-wide rights: a pod may use any service account of its own namespace.

### 6.4 Template (`main.tf`)

Reuses the `portfolio` structure: two PVCs (`workspaces`, `state`), a
`Recreate` Deployment, the same startup script for asdf, VS Code server and
kubeconfig. Differences:

| Aspect | `portfolio` | `cluster-admin` |
|--------|-------------|-----------------|
| Namespace | `coder-workspaces` | `coder-admin` |
| Service account | `workspace` | `cluster-reader` or `cluster-admin` (parameter `access`) |
| Parameters | project, image, CPU, memory, disk | `access` only |
| Image | `devops` or `python` | `devops` |
| Repository | chosen | `k8s-home-lab`, `helm-charts-repo` |
| Browser IDE | – | `code-server` module |
| kubeconfig namespace | `coder-dev` | `argocd` |
| Autostop | template default | 1 h, activity bump |
| Priority | default | `coder-admin` |

Access level parameter:

```hcl
data "coder_parameter" "access" {
  name         = "access"
  display_name = "Access level"
  default      = "read-only"
  mutable      = true
  option {
    name  = "read-only (cluster-reader)"
    value = "read-only"
  }
  option {
    name  = "admin (cluster-admin)"
    value = "admin"
  }
}
```

The service account follows from it; the environment variable
`CLUSTER_ACCESS` (same value) drives the prompt (K7) and a Coder metadata
item, so the dashboard shows the level as well.

### 6.5 Dotfiles with chezmoi

The home directory comes from the image and is reset on every start (as in
`portfolio`), so the startup script applies the dotfiles every time:

```sh
chezmoi init https://github.com/nolte/workstation.git   # first start
chezmoi apply --exclude=scripts,externals --force --no-tty
```

- The chezmoi source lives on the state volume (`/persist/chezmoi`); later
  starts pull it (`chezmoi git -- pull --ff-only`) instead of cloning again.
  `~/.config/chezmoi/chezmoi.toml` is written on every start and sets
  `sourceDir` and the template data `git_name`, `git_email` from the Coder
  account.
- The repository has no `.chezmoi.*.tmpl`, so `init` asks no questions and
  runs without a terminal.
- `--exclude=scripts` skips the `run_onchange_*` scripts (asdf packages,
  Python virtual environments). They duplicate what the `devops` image ships
  and would add minutes to every start.
- To check during the spike, may need `.chezmoiignore` entries or a
  `coder` condition in the templates of nolte/workstation:
  - `dot_tool-versions` in `$HOME` overrides the image's global tool
    versions; versions the image lacks answer "No version is set".
  - `dot_gitconfig.tmpl` replaces the commit identity of the `git-config`
    module and must keep the `gh` credential helper working (set through
    `GIT_CONFIG_*`, so it survives).
  - `modify_dot_claude.json` touches `~/.claude.json`; Claude Code reads its
    config from `CLAUDE_CONFIG_DIR` on the state volume.
  - `.chezmoiexternal.toml` (zsh plugins, taskfile collection) is skipped
    with `--exclude=externals`: the image ships the taskfile collection, but
    not as a git clone, so chezmoi's `git pull` on it fails (found in the
    spike).
- A failed `chezmoi` run MUST NOT fail the workspace start: the shell then
  starts with the image defaults and the startup log shows the error.

### 6.6 Why a parameter and not two kubeconfig contexts

Two contexts in one pod (reader default, admin by `--context`) would need both
tokens in the pod. Every process in it, VS Code extensions and Claude Code
included, could then use the admin token. With the parameter, switching needs
a workspace restart through an authenticated Coder session, and the pod only
ever holds one token.

## 7. Acceptance criteria

1. In read-only mode `kubectl auth can-i --list` shows no write verbs;
   `kubectl get nodes,pv,crd -A` and `kubectl logs` across namespaces work;
   `kubectl get secrets -A` is forbidden.
2. In admin mode `kubectl auth can-i '*' '*' -A` returns `yes`.
3. Switching the parameter restarts the workspace; afterwards
   `/var/run/secrets/kubernetes.io/serviceaccount/token` belongs to the other
   service account (`kubectl auth whoami`).
4. `argocd --core app list` works without login in admin mode (Q8).
5. A workspace opened in a fresh browser profile without Coder CLI reaches a
   terminal and code-server with `/workspaces` (`k8s-home-lab`,
   `helm-charts-repo`) open.
6. After start, the files managed by chezmoi are in `$HOME`
   (`chezmoi status --exclude=scripts,externals` reports only
   `.tool-versions`, which keeps the image's versions),
   and `kubectl`, `helm` and `asdf current` still resolve the image's
   versions.
7. An idle workspace stops after one hour.
8. A `portfolio` workspace still cannot read anything outside `coder-dev`.
9. Argo CD shows the `coder` application `Synced`/`Healthy` with the new
   objects.

## 8. Risks

| # | Risk | Mitigation |
|---|------|------------|
| R1 | In Coder OSS every user may use every template; template permissions are a Premium feature. Any Coder user could start an admin workspace. | Single-user Coder; disable sign-ups; Keycloak restricts who can log in. Revisit if Coder gets more users. |
| R2 | Whoever can create pods in `coder-admin` has cluster-admin. This includes Coder's own service account: a compromised Coder means a compromised cluster. | Accepted by design. Keep Coder updated; no other workload in `coder-admin`; OIDC + MFA (A3). |
| R3 | Foreign device may be compromised (keylogger, session theft). | MFA, short sessions (A4), read-only default, autostop. Admin mode only when needed. Log out and close the browser after use. |
| R4 | Supply chain: `devops:latest`, IDE extensions and npm packages run with the pod's token. | Read-only default; pin the image by digest once Renovate tracks it; no extensions beyond the defaults. |
| R5 | Claude Code acts with the pod's rights. | Ask rules for mutating commands (E8); read-only default. |
| R6 | Coder exposed to the internet. | Not in the spike (Q1). Before that: OIDC + MFA (Q2) and a path that authenticates before Coder. |
| R7 | chezmoi applies files from a public repository with the pod's rights. | Same trust as on the workstation; the repository is the operator's own. Scripts are excluded (6.5). |

## 9. Open questions

| # | Question | Proposal |
|---|----------|----------|
| Q1 | How is Coder reached from outside? | **Deferred.** The spike uses kind with node port 30080. Later: an authenticating reverse proxy (Cloudflare Access or ingress + Keycloak); a VPN client on the foreign device is ruled out by A1. |
| Q2 | OIDC via Keycloak with MFA for Coder? | **Later.** `CODER_OIDC_*` against the existing Keycloak realm; until then password login with A4. |
| Q3 | Where do the personal settings come from? | **Decided:** chezmoi repository nolte/workstation, see E6 and 6.5. |
| Q4 | Should other clusters (talos-home-lab, talos-rpi-lab) be reachable? | Later: kubeconfigs from Vault per session, read on demand, never stored on the volume. |
| Q5 | Kubernetes audit logging? | **Not in focus.** T1 only keeps the service account unique so that a later audit policy can attribute changes. |
| Q6 | Vault access from the workspace (`vault` CLI)? | Out of scope for v1; Kubernetes auth with the `cluster-reader` SA as a later option. |
| Q8 | Does `argocd --core` work without reading secrets? | **Decided (spike):** no. Its settings cache watches secrets in `argocd` and the command stops with "timed out waiting for settings cache to sync". `list` on secrets cannot be narrowed by `resourceNames`, so K3 stays strict: read-only mode uses `kubectl get applications -n argocd`, `argocd --core` works in admin mode. |
| Q7 | Share the startup script with `portfolio`, or copy? `coder templates push` uploads only the template directory, so a local Terraform module outside it is not included. | Copy for now; extract into a registry module only if a third template appears. |

## 10. Implementation steps

1. RBAC, namespace, PriorityClass in `deploy/kustomize/workspaces`; add
   `coder-admin` to `workspaceNamespaces`. Verify acceptance criteria 1–2 with
   `kubectl auth can-i --as=system:serviceaccount:coder-admin:…`.
2. `k9s`, `stern` and `chezmoi` in the `devops` image
   (nolte/vscode-devcontainers), if missing.
3. `templates/cluster-admin/main.tf` and `README.md`; extend the push task.
4. Template settings: autostop 1 h, no autostart (`coder templates edit`, put
   into the push task so Git stays the source).
5. chezmoi in the startup script (6.5); adjust nolte/workstation where the
   checks in 6.5 show conflicts.
6. Claude Code ask rules for mutating cluster commands.
7. Run acceptance criteria 3–9 on the kind cluster (`task coder:recreate`).
8. Later, before using it outside the home network: Q2, then Q1.

## 11. Spike results (kind, 2026-12-17)

| Criterion | Result |
|-----------|--------|
| 1 read-only rights | passed: nodes, PVs, CRDs, Argo CD and CNPG resources, logs, events readable; secrets, exec, port-forward, delete, patch forbidden |
| 2 admin rights | passed: `kubectl auth can-i '*' '*' -A` → `yes` |
| 3 switch | passed: restart with the other service account (`kubectl auth whoami`). The Coder CLI does not change a stored mutable parameter (`update`, `restart`, `start` ignore `--parameter`); the dashboard and the API (`rich_parameter_values` on a start build) do |
| 4 `argocd --core` | passed in admin mode; read-only see Q8 |
| 5 browser only | code-server answers on its health check; not yet opened from a foreign device |
| 6 chezmoi and tools | passed after excluding externals; `k9s` 0.60.0, `stern` 1.35.0 via asdf, kept across restarts; image versions intact |
| 7 autostop | template default TTL and activity bump 1 h, workspace deadline set, no autostart |
| 8 portfolio | unchanged: no rights in `coder-admin`, no `nodes` |
| 9 Argo CD | `coder` Synced/Healthy; the RBAC objects were applied with `kubectl` because the Application reads `master` |

Findings:

- The first start pulls the 1.8 GB `devops:latest` image (`imagePullPolicy:
  Always`); on kind it took almost nine minutes. Later starts reuse it unless
  the weekly build changed. This conflicts with G1 (two minutes) for the first
  start after a rebuild; pinning the image by digest (R4) would also fix this.
- `CODER_EXTERNAL_AUTH_GITHUB_DEFAULT_PROVIDER_ENABLE` makes Coder 2.40.1
  crash: every `CODER_EXTERNAL_AUTH_*` variable is read as a numbered
  provider. Set as flag through `coder.commandArgs` instead.
