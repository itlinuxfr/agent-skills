# agent-skills

A personal, tool-agnostic repository of AI agent skills (`SKILL.md`), portable
across Claude Code, Antigravity CLI (`agy`), and GitHub Copilot.

## Where things are

| Path | Content |
|---|---|
| `skills/` | **Single source of truth.** One directory per skill + `_shared/` |
| `skills/_shared/references/standard.md` | Numbered Helm rules (`STR`, `VAL`, `TPL`, `CRD`, `REL`) |
| `skills/_shared/references/standard-pods.md` | Workload rules (`WKL`), for charts that render pods |
| `skills/_shared/references/pod-security-context.md` | Security context reference, Kubernetes and OpenShift |
| `skills/_shared/references/openshift.md` | OpenShift `Route`, DNS/router NetworkPolicies, and cluster specifics |
| `skills/_shared/references/secrets-gitops.md` | GitOps secrets (`ExternalSecret`, `SealedSecret`, `existingSecret`) |
| `skills/_shared/references/gateway-api.md` | Gateway API (`HTTPRoute`) patterns |
| `skills/_shared/references/method.md` | Standing rules, language, git, scenarios, render diff |
| `scripts/install.sh` / `scripts/install.ps1` | Multi-tool symlink / junction installers |
| `scripts/validate.sh` / `scripts/validate.ps1` | Frontmatter, line-limit, and relative-link validator |

## Rules for changes

1. Edit `skills/` directly. Never duplicate skills per assistant.
2. Use standard relative Markdown links for shared references
   (e.g. `[standard.md](../_shared/references/standard.md)`), never tool-specific
   variables such as `${CLAUDE_SKILL_DIR}`.
3. Keep `skills/` flat (`skills/<skill-name>/SKILL.md`) so automatic discovery
   and symlink installation work across all assistants.
4. Rule IDs in `standard.md` and `standard-pods.md` are stable: never renumber.
   A dropped rule is marked *retired*, a new one takes the next number.
5. A rule lives in the standard, a way of working in `method.md`, a procedure in
   the skill. Do not duplicate one in another: link to it.
6. The Helm skills make the assistant write no tracking file: only files that
   belong to Helm, inside the chart.
7. Document a command only after running it. Otherwise state that it was not
   verified, as in `helm-chart-review/references/tools.md`.
8. Any imported or adapted external skill must be recorded in the
   "Skills Inventory & Upstream Sources" table of `README.md` (repository URL,
   exact path, commit SHA, sync date, license) and credited in an "Origin"
   section of the files concerned.
9. Never store company-specific or sensitive data in this public repository.
10. Everything in this repository is written in English. The skills themselves
    tell the assistant to reply in the user's language.
11. No commit, push, or release without an explicit request.

## Format of a skill

Constraints common to Claude Code, Antigravity CLI, and GitHub Copilot:

- one directory per skill under `skills/<skill-name>/`, containing `SKILL.md`;
- YAML frontmatter starts on the first line (`---`);
- `name` identical to the directory name, lowercase with hyphens;
- `description`: what the skill does and when to use it, main use case first,
  1,024 characters at most — it is the only text read to decide whether the skill
  triggers;
- `compatibility`: required and optional tools, in one or two sentences (500
  characters at most); keep it in step with `README.md`;
- `SKILL.md` under 500 lines; progressive disclosure goes into `references/`,
  linked from `SKILL.md` (an unlinked file is never read).

## Verifying a change

- Run `scripts/validate.ps1` (Windows) or `scripts/validate.sh` (Linux/macOS/WSL).
- Test installer changes with `scripts/install.ps1 -Target all -DryRun` or
  `scripts/install.sh --target all --dry-run`.
- For Helm templates and commands, replay them on a throwaway chart with
  `helm lint --strict`, `helm template`, and `helm unittest`.
