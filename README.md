# agent-skills

A lightweight, audited, versioned collection of AI agent skills in the standard
`SKILL.md` format — "dotfiles for AI agents", portable across:

- **Claude Code**
- **Antigravity CLI (`agy`)**
- **GitHub Copilot**

No company-specific or sensitive data is stored in this repository. Project-level
context belongs in each target repository's `CLAUDE.md`, `AGENTS.md`, or
`.github/copilot-instructions.md`.

## Skills Inventory & Upstream Sources

| Skill | Domain | Purpose | Upstream Source | Upstream Path | Commit / Date | License |
|---|---|---|---|---|---|---|
| `helm-chart-review` | Helm | Audit a chart against the standard (read-only) | [foxj77/claude-code-skills](https://github.com/foxj77/claude-code-skills) (adapted) | `helm-chart-review/` | Adapted (OpenShift + Argo CD) | MIT |
| `helm-chart-maintenance` | Helm | Fix an existing chart, one finding per commit, with render diff | [foxj77/claude-code-skills](https://github.com/foxj77/claude-code-skills) (adapted) | `helm-chart-maintenance/` | Adapted (OpenShift + Argo CD) | MIT |
| `helm-chart-development` | Helm | Create a compliant chart from version 0.1.0 | [foxj77/claude-code-skills](https://github.com/foxj77/claude-code-skills) (adapted) | `helm-chart-development/` | Adapted (OpenShift + Argo CD) | MIT |
| `helm-chart-testing` | Helm | Write and repair `helm unittest` tests (`tests/` only) | [foxj77/claude-code-skills](https://github.com/foxj77/claude-code-skills) (adapted) | `helm-chart-testing/` | Adapted (OpenShift + Argo CD) | MIT |
| `helm-chart-docs` | Helm | Generate or update `README.md` with `helm-docs` | Original | — | — | — |
| `k8s-manifest-generator` | Kubernetes | Create production-ready K8s manifests (Deployments, Services, ConfigMaps, Secrets) | [wshobson/agents](https://github.com/wshobson/agents) | `plugins/kubernetes-operations/skills/k8s-manifest-generator` | `0f73766` (synced 2026-12-26) | MIT |
| `k8s-security-policies` | Security | Implement NetworkPolicies, Pod Security Standards, RBAC, and OPA Gatekeeper | [wshobson/agents](https://github.com/wshobson/agents) (adapted for OpenShift) | `plugins/kubernetes-operations/skills/k8s-security-policies` | `a699526` (synced 2026-12-26) | MIT |
| `gitops-workflow` | GitOps | Implement GitOps workflows with Argo CD, Flux, Rollouts, and External Secrets | [wshobson/agents](https://github.com/wshobson/agents) | `plugins/kubernetes-operations/skills/gitops-workflow` | `46891e7` (synced 2026-12-26) | MIT |

> Every newly imported or synced external skill must record its exact upstream
> repository URL, skill path, commit SHA, and sync date in the table above.

## Installation

All skills live in a single tool-agnostic directory (`skills/`) using standard
relative links. Install them via symlinks (Linux/macOS/WSL) or directory
junctions (Windows) so updates are pulled in one `git pull`.

### Global installation

| Target flag | Destination | Used by |
|---|---|---|
| `agents` | `~/.agents/skills/` | Claude Code, GitHub Copilot, Antigravity CLI |
| `claude` | `~/.claude/skills/` | Claude Code |
| `copilot` | `~/.copilot/skills/` | GitHub Copilot |
| `agy` | `~/.gemini/config/skills/` | Antigravity CLI |

```bash
# Linux / macOS / WSL (preview first with --dry-run)
./scripts/install.sh --target all --dry-run
./scripts/install.sh --target all

# Uninstall symlinks pointing to this repo
./scripts/install.sh --target all --uninstall
```

```powershell
# Windows PowerShell (uses directory junctions, no admin rights required)
.\scripts\install.ps1 -Target all -DryRun
.\scripts\install.ps1 -Target all

# Uninstall junctions pointing to this repo
.\scripts\install.ps1 -Target all -Uninstall
```

### Project-level installation

Install into `<repo>/.agents/skills/` (recognized by Claude Code, GitHub
Copilot, Antigravity CLI, and Gemini CLI):

```bash
./scripts/install.sh --project /path/to/your-repo
```

```powershell
.\scripts\install.ps1 -Project C:\path\to\your-repo
```

The `_shared/` directory is linked alongside the skills so relative references
(`../_shared/references/*.md`) resolve cleanly.

## Helm Skills Collection

The five `helm-chart-*` skills audit, fix, create, document, and test Helm
charts against a single written standard, designed for charts deployed by
Argo CD on OpenShift (operator CRDs as well as application charts).

### Principles

- **A single standard**, [standard.md](skills/_shared/references/standard.md):
  numbered rules (`TPL-02`, `CRD-07`…). Every finding and every fix refers to it.
- **No tracking files**: the skills only write files that belong to Helm, inside
  the chart. The audit report stays in the conversation, work in progress lives
  on a git branch, and exceptions go in the chart's `README.md` ("Accepted
  deviations").
- **A render diff for every fix**: `helm template` before and after, compared,
  with a resource identity check (`yq`). A renamed or deleted resource stops
  everything.

| Class | Meaning | Who decides |
|---|---|---|
| A | Rendered output does not change | The assistant |
| B | Rendered content changes, resource identity does not | The assistant, with diff shown, reviewed in PR |
| C | Touches values keys or resource identity | You, explicitly |

### Requirements (Helm skills)

No skill installs anything: when a required tool is missing, the skill says so
and stops; optional tools are skipped and reported.

| Tool | Needed by | Required? |
|---|---|---|
| [`helm`](https://helm.sh/docs/intro/install/) | All `helm-chart-*` skills | Yes |
| `git` (chart in a git repo) | `maintenance`, `development`, `testing`, `docs` | Yes |
| `bash` | All `helm-chart-*` skills | Yes |
| [`yq`](https://github.com/mikefarah/yq) | `maintenance` (resource identity check) | Yes |
| [`helm unittest`](https://github.com/helm-unittest/helm-unittest) | `testing` (`review`, `maintenance`, `development` when installed) | Yes for `testing` |
| [`helm-docs`](https://github.com/norwoodj/helm-docs) | `docs` (`development` when installed) | Yes for `docs` |
| [`dyff`](https://github.com/homeport/dyff) | `maintenance` (YAML-aware diff, falls back to `diff`) | Optional |
| `pluto`, `kubeconform`, `trivy`, `kubescape`, `polaris` | `review` | Optional |
| `oc` or `kubectl` (with cluster access) | `review`, `development` (CRD schemas) | Optional |

### Usage examples

```text
/helm-chart-review charts/openshift-egressips
/helm-chart-maintenance charts/openshift-egressips TPL-06 VAL-05
/helm-chart-development trident-backend: declare one Trident NFS backend per cluster
/helm-chart-testing charts/openshift-egressips
```

## Repository layout

```text
AGENTS.md                    contribution rules, read by assistants
CLAUDE.md                    pointer to AGENTS.md for Claude Code
scripts/
├── install.sh               symlink installer (Linux / macOS / WSL)
├── install.ps1              junction installer (Windows PowerShell)
├── validate.sh              structure, frontmatter & link check (Bash)
└── validate.ps1             structure, frontmatter & link check (PowerShell)

skills/
├── _shared/references/
│   ├── standard.md          Helm rules STR, VAL, TPL, CRD, REL
│   ├── standard-pods.md     Helm workload rules WKL
│   ├── pod-security-context.md  security contexts, Kubernetes & OpenShift
│   ├── openshift.md         OpenShift Route, NetworkPolicies, and cluster specifics
│   ├── secrets-gitops.md    ExternalSecret, SealedSecret, and existingSecret patterns
│   ├── gateway-api.md       Gateway API HTTPRoute patterns
│   └── method.md            standing rules, language, git, scenarios, render diff
├── helm-chart-review/
├── helm-chart-maintenance/
├── helm-chart-development/
├── helm-chart-testing/
├── helm-chart-docs/
├── k8s-manifest-generator/
├── k8s-security-policies/
└── gitops-workflow/
```

## Validation

```bash
./scripts/validate.sh
# or on Windows PowerShell:
.\scripts\validate.ps1
```

## Limits

- The assistant may skip a step or misclassify a finding. Always read the pasted
  command outputs.
- A render diff is only as good as the values files provided. A cluster missing
  from the scenarios is not covered.
