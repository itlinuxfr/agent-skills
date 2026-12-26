#!/usr/bin/env bash
# Installs skills from this repository via symlinks into one or more assistant
# skill directories (global or project-level).
#
# Examples:
#   scripts/install.sh --target all --dry-run
#   scripts/install.sh --target claude --target agy
#   scripts/install.sh --project /path/to/my-repo
#   scripts/install.sh --target all --uninstall
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS_DIR="$ROOT/skills"

TARGETS=()
PROJECT_DIR=""
DRY_RUN=false
UNINSTALL=false

usage() {
  cat <<'EOF'
Usage: scripts/install.sh [options]

Options:
  -t, --target <name>   Global target: agents, claude, copilot, agy, or all.
                        May be passed multiple times.
  -p, --project <dir>   Project root: installs into <dir>/.agents/skills.
  -n, --dry-run         Show actions without creating or removing symlinks.
  -u, --uninstall       Remove symlinks pointing into this repository.
  -h, --help            Show this help message.

Global target paths:
  agents   ~/.agents/skills
  claude   ~/.claude/skills
  copilot  ~/.copilot/skills
  agy      ~/.gemini/config/skills
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -t|--target)
      [ $# -ge 2 ] || { echo "Error: --target requires a value" >&2; exit 1; }
      TARGETS+=("$2")
      shift 2
      ;;
    -p|--project)
      [ $# -ge 2 ] || { echo "Error: --project requires a directory" >&2; exit 1; }
      PROJECT_DIR="$2"
      shift 2
      ;;
    -n|--dry-run)
      DRY_RUN=true
      shift
      ;;
    -u|--uninstall)
      UNINSTALL=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

DEST_DIRS=()

add_dest() {
  local d="$1"
  local existing
  for existing in "${DEST_DIRS[@]+"${DEST_DIRS[@]}"}"; do
    [ "$existing" = "$d" ] && return 0
  done
  DEST_DIRS+=("$d")
}

for t in "${TARGETS[@]+"${TARGETS[@]}"}"; do
  case "$t" in
    agents)  add_dest "$HOME/.agents/skills" ;;
    claude)  add_dest "$HOME/.claude/skills" ;;
    copilot) add_dest "$HOME/.copilot/skills" ;;
    agy)     add_dest "$HOME/.gemini/config/skills" ;;
    all)
      add_dest "$HOME/.agents/skills"
      add_dest "$HOME/.claude/skills"
      add_dest "$HOME/.copilot/skills"
      add_dest "$HOME/.gemini/config/skills"
      ;;
    *)
      echo "Error: unknown target '$t' (expected: agents, claude, copilot, agy, all)" >&2
      exit 1
      ;;
  esac
done

if [ -n "$PROJECT_DIR" ]; then
  add_dest "${PROJECT_DIR%/}/.agents/skills"
fi

if [ ${#DEST_DIRS[@]} -eq 0 ]; then
  echo "Error: specify at least one --target or --project." >&2
  usage >&2
  exit 1
fi

# Collect entries to link: every skill directory containing SKILL.md + _shared if present.
ITEMS=()
for entry in "$SKILLS_DIR"/*; do
  [ -d "$entry" ] || continue
  base="$(basename "$entry")"
  if [ "$base" = "_shared" ] || [ -f "$entry/SKILL.md" ]; then
    ITEMS+=("$base")
  fi
done

run_cmd() {
  if [ "$DRY_RUN" = true ]; then
    echo "[dry-run] $*"
  else
    "$@"
  fi
}

for dest in "${DEST_DIRS[@]}"; do
  echo "==> $dest"
  if [ "$UNINSTALL" = false ] && [ ! -d "$dest" ]; then
    run_cmd mkdir -p "$dest"
  fi

  for item in "${ITEMS[@]}"; do
    src="$SKILLS_DIR/$item"
    dst="$dest/$item"

    if [ "$UNINSTALL" = true ]; then
      if [ -L "$dst" ]; then
        target="$(readlink "$dst")"
        if [ "$target" = "$src" ]; then
          run_cmd rm "$dst"
          echo "  removed $dst"
        else
          echo "  skip $dst (points elsewhere: $target)"
        fi
      fi
      continue
    fi

    if [ -L "$dst" ]; then
      target="$(readlink "$dst")"
      if [ "$target" = "$src" ]; then
        echo "  ok $item (already linked)"
      else
        echo "  skip $item (existing symlink -> $target)"
      fi
    elif [ -e "$dst" ]; then
      echo "  skip $item (non-symlink already exists at $dst)"
    else
      run_cmd ln -s "$src" "$dst"
      echo "  linked $item -> $src"
    fi
  done
done
