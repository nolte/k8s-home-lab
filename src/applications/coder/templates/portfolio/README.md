---
display_name: nolte Portfolio
description: Workspace for one nolte portfolio repository on the matching dev container image
icon: /icon/k8s.png
tags: [kubernetes, portfolio, devcontainer]
---

# nolte portfolio workspace

<!--summary-start-->
One workspace per portfolio repository or project group. The workspace clones
`github.com/nolte/<repo>` into `/workspaces/<repo>` and starts on the prebuilt
image from [nolte/vscode-devcontainers](https://github.com/nolte/vscode-devcontainers)
that matches the repository's tooling:

| Image    | Content                                                                         | Repositories                                                                                                                         |
|----------|---------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------|
| `devops` | gh, kubectl, helm, kustomize, kubectx, argocd, terraform, tflint, vault, jq, yq, ansible, pre-commit, Task, Vale, Node.js, Claude Code | k8s-home-lab, helm-charts-repo, terraform-github-bootstrap, ansible-reachy-mini-bootstrap, vscode-devcontainers                |
| `python` | Python 3.14, gh, pre-commit, tox, Task, Vale, Node.js, Claude Code | blog, cookiecutter-gh-project, gh-plumbing, taskfiles, vale-style, workstation |
<!--summary-end-->

The *Image* parameter overrides the choice. Add a repository to `local.repos`
in [`main.tf`](main.tf). A repository that belongs to a project group is offered only as
part of the group.

### Project groups

A project group clones several repositories side by side into `/workspaces`
and opens `/workspaces` itself: VS Code lists every repository in Source
Control, and Claude Code works across them. Groups live in `local.groups`:

| Project            | Image    | Repositories                                                                                                  |
|--------------------|----------|---------------------------------------------------------------------------------------------------------------|
| `claude-plugins-all` | `python` | claude-android-engineering, claude-goose, claude-home-assistant, claude-job-search, claude-reachy-mini, claude-shared |
| `kamerplanter-all` | `python` | kamerplanter, kamerplanter-android, kamerplanter-appliance, kamerplanter-goose, kamerplanter-ha, kamerplanter-infrastructure |

The image has no Android SDK, so kamerplanter-android can be edited but not built.

In `claude-plugins-all`, the installed plugins are the published versions. To
try a working copy, start Claude Code with it, for example
`claude --plugin-dir /workspaces/claude-shared/plugins/nolte-engineering`.

## Parameters

| Parameter           | Mutable | Description                                            |
|---------------------|---------|--------------------------------------------------------|
| Project             | no      | Repository or project group, cloned once into `/workspaces`; clone further repositories by hand |
| Image               | yes     | `auto` (from the project), `devops` or `python`        |
| CPU, Memory         | yes     | Container limits                                       |
| Workspace disk size | no      | Persistent volume on `/workspaces`                     |
| Git name, email     | yes     | Commit identity, defaults to the Coder account         |

## Storage

Two persistent volumes, so that project groups, which open `/workspaces`,
show only repositories:

| Volume       | Mount         | Size                  | Content                         |
|--------------|---------------|-----------------------|---------------------------------|
| `workspaces` | `/workspaces` | *Workspace disk size* | the repositories                |
| `state`      | `/persist`    | 10 GB                 | tool state and caches, see below |

| Path                     | Used as                                                                  |
|--------------------------|--------------------------------------------------------------------------|
| `/persist/claude`        | `CLAUDE_CONFIG_DIR`: Claude Code settings, history, plugins              |
| `/persist/gh`            | `GH_CONFIG_DIR`: the GitHub login                                        |
| `/persist/asdf`          | `~/.asdf`: the image's tools, synced in on every start, plus the versions repositories pin |
| `/persist/vscode-server` | `~/.vscode-server`: the VS Code server, downloaded once per VS Code version |

Everything else in `$HOME` comes from the image and is reset on restart.
Deleting the `state` volume resets tools and logins and keeps the repositories.

A repository's `.tool-versions` overrides the image's tool versions; until
they are installed, asdf answers "No version is set". Run `asdf install` once
in the repository. Pinned Python versions are compiled from source, which takes
several minutes. Versions dropped from the image stay on the state volume.

The images enable Task's remote Taskfiles (`TASK_X_REMOTE_TASKFILES=1`) and
trust `raw.githubusercontent.com` in `~/.taskrc.yml`, so the repositories'
includes from nolte/taskfiles load without a prompt. Task versions older than
the image's ignore that trust setting and stop with "no terminal" outside a
terminal; there, run `task --yes …`.

The first start copies the image's asdf tools to the state volume (1.3 GB for
`devops`); later starts copy only new versions. The startup script also removes
download locks the VS Code server left behind: a stale lock would keep VS Code
on "Downloading VS Code Server" forever.

## GitHub

Public repositories clone without credentials. To push, log in once in the
workspace with a personal access token (fine-grained, limited to the
repositories you work on, with an expiry date):

```sh
gh auth login --hostname github.com --git-protocol https
```

`GH_CONFIG_DIR` keeps the login on the state volume (`/persist/gh`,
stored in plain text there), and git uses it for `github.com` through
`GIT_CONFIG_*` environment variables, so both survive restarts.

## Claude Code

Claude Code comes with the image (`/usr/local/share/nvm/current/bin/claude`);
the `claude-code` module only configures it and opens it in the repository.
Pass `claude_code_oauth_token` (from `claude setup-token`) as template
variable, or log in inside the workspace.

### Plugins

Every workspace installs the portfolio plugins from the
[nolte/claude-shared](https://github.com/nolte/claude-shared) marketplace
(`nolte-shared`, `nolte-engineering`, `nolte-planning`), plus the plugins of
its project group (`plugins` in `local.groups`):

| Project            | Additional plugins                                                         |
|--------------------|----------------------------------------------------------------------------|
| `claude-plugins-all` | `nolte-claude-dev` (authoring and review of skills and agents) |
| `kamerplanter-all` | `claude-home-assistant` (nolte/claude-home-assistant), `nolte-goose` (nolte/claude-goose) |

They are installed with user scope into `CLAUDE_CONFIG_DIR` on the state volume and
updated on every start; restart Claude Code to load an update. Add a
marketplace to `local.marketplaces` before using its plugins.

## Docs

The shared tasks come from [nolte/taskfiles](https://github.com/nolte/taskfiles),
as on a workstation set up by [nolte/workstation](https://github.com/nolte/workstation):
the images clone the collection into `~/.local/share/taskfile-collection`,
ship the global `~/Taskfile.yml` that includes it, and the MkDocs environment
`~/.venvs/docs` (same pins as `requirements-mkdocs.txt` in nolte/workstation).
In a repository that includes the mkdocs module, or with the global Taskfile
(`task -g`) anywhere:

```sh
task mkdocs:start   # mkdocs serve on localhost:8001, with live reload
task mkdocs:build   # strict build, as in CI
task -g --list      # tasks of the global Taskfile
```

Repositories with their own docs lock file (claude-shared,
vscode-devcontainers) build a `.venv` in the repository with `task setup`;
it lives on the volume.

To preview, open the workspace in VS Code through the Coder extension: it
forwards port 8001, so the site opens on `http://localhost:8001` on your
machine. Without VS Code: `coder port-forward <workspace> --tcp 8001:8001`. In a
project group, give every site its own port, for example
`task mkdocs:start MKDOCS_PORT=8002`.

A dashboard app is left out on purpose: behind Coder's path-based proxy the
live reload and the absolute `site_url` paths of `mkdocs serve` break, and
subdomain apps need a wildcard DNS name the kind cluster doesn't have.

## Kubernetes

Workspace pods run in the `coder-workspaces` namespace with the service account
`workspace`. It may edit everything in `coder-dev` (the built-in `edit` role:
deployments, services, config, secrets, logs, exec, port-forward) and nothing
anywhere else. The startup script writes `~/.kube/config` with the context
`coder-dev`, so `kubectl`, `helm` and `skaffold` deploy there without flags.
Only the `devops` image ships `kubectl` and `helm`.

Namespaces, service account and role binding come from
[`deploy/kustomize/workspaces`](../../deploy/kustomize/workspaces).

## Limits

- No Docker daemon: no kind clusters and no image builds in the workspace.
- Skaffold projects that build with the local Docker daemon and deploy to
  `default` (e.g. kamerplanter) need a profile with a cluster build, a registry
  the cluster pulls from and the `coder-dev` namespace.
