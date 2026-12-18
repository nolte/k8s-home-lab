---
display_name: Cluster Admin
description: Browser workspace with cluster-wide access, read-only by default
icon: /icon/k8s.png
tags: [kubernetes, admin]
---

# cluster-admin workspace

<!--summary-start-->
Looks after the cluster Coder runs in, from any browser: code-server and the
web terminal, nothing to install on the device. The workspace clones
`nolte/k8s-home-lab` and `nolte/helm-charts-repo` side by side into
`/workspaces`.
<!--summary-end-->

Requirements and design:
[`specs/cluster-admin-workspace.md`](../../specs/cluster-admin-workspace.md).

## Access level

<!--access-start-->
| Parameter `Access level` | Service account | Rights |
|--------------------------|-----------------|--------|
| `read-only` (default) | `coder-admin/cluster-reader` | get/list/watch cluster-wide, no secrets, no exec, attach or port-forward |
| `admin` | `coder-admin/cluster-admin` | `cluster-admin` |

Change it in the dashboard (workspace → *Settings* → *Parameters*, then
restart); the workspace comes back with the other service account, the pod
only ever holds one token. The CLI keeps the stored value: `coder update`,
`coder restart` and `coder start` ignore `--parameter access=…` for an
existing workspace. The prompt shows `k8s:read-only` (green) or
`k8s:admin` (red), the dashboard shows *Access level*. Switch back to
`read-only` when done.
<!--access-end-->

Service accounts, roles and bindings come from
[`deploy/kustomize/workspaces/admin-rbac.yaml`](../../deploy/kustomize/workspaces/admin-rbac.yaml),
not from this template. A new operator's custom resources stay invisible in
read-only mode until its API group is added there.

`~/.kube/config` has one context, `in-cluster`, with the namespace `argocd`.
`argocd --core` uses it without a login in admin mode only: it reads secrets
in `argocd` and stops with "timed out waiting for settings cache to sync"
otherwise. In read-only mode use `kubectl get applications -n argocd`.

## Environment

<!--environment-start-->
- `devops` image, pinned by digest (`local.image`, updated by Renovate),
  `k8s-home-lab` and `helm-charts-repo` cloned into
  `/workspaces/<name>` (`local.repos`); code-server opens `/workspaces`.
- `k9s` and `stern` are installed with asdf onto the state volume on the
  first start, until the image ships them (`local.extra_tools`).
- Dotfiles from the chezmoi repository nolte/workstation, applied on every
  start without its `run_*` scripts and externals (`~/.gitconfig`,
  `~/taskfile.yaml`, `~/.claude.json`). The image's `~/.tool-versions` wins over
  the workstation's, so the image's tool versions keep working. A failing
  chezmoi run only prints a warning.
- Claude Code with the portfolio plugins; it asks before commands that
  change the cluster (`local.claude_ask`, including `argocd --core ...`), in
  both modes. The rules match command prefixes only, so `kubectl -n x delete`
  or raw API calls are not caught: a convenience gate, not a security
  boundary. The boundary is the read-only default.
- The agent token is passed from a Secret (`coder-<id>-agent-token`), so
  `cluster-reader` cannot read it from the Deployment spec.
- State volume `/persist` as in the `portfolio` template, plus
  `/persist/code-server` and `/persist/chezmoi`.
<!--environment-end-->

## Schedule

`task coder:template-push TEMPLATE=cluster-admin` also sets the
default autostop and the activity bump to one hour. Coder OSS cannot forbid
autostart; don't set one.

## Push

```sh
CODER_SESSION_TOKEN=<token> task coder:template-push TEMPLATE=cluster-admin
```
