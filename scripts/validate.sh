#!/usr/bin/env bash
# Validates skill structure, frontmatter, line limits, and relative Markdown links.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS_DIR="$ROOT/skills"
ERRORS=0

fail() {
  echo "ERROR: $1" >&2
  ERRORS=$((ERRORS + 1))
}

# 1. Check no leftover CLAUDE_SKILL_DIR
if grep -rnF 'CLAUDE_SKILL_DIR' "$SKILLS_DIR" >/dev/null 2>&1; then
  fail "Found leftover CLAUDE_SKILL_DIR under skills/"
  grep -rnF 'CLAUDE_SKILL_DIR' "$SKILLS_DIR" >&2
fi

# 2. Validate each skill directory
for dir in "$SKILLS_DIR"/*; do
  [ -d "$dir" ] || continue
  name="$(basename "$dir")"
  [ "$name" = "_shared" ] && continue

  skill_file="$dir/SKILL.md"
  if [ ! -f "$skill_file" ]; then
    fail "$name: missing SKILL.md"
    continue
  fi

  first_line="$(head -n 1 "$skill_file" | tr -d '\r')"
  if [ "$first_line" != "---" ]; then
    fail "$name/SKILL.md: frontmatter must start on line 1"
  fi

  fm_name="$(awk '/^---$/{c++; next} c==1 && /^name:/{sub(/^name:[[:space:]]*/, ""); gsub(/\r/, ""); print; exit}' "$skill_file")"
  if [ "$fm_name" != "$name" ]; then
    fail "$name/SKILL.md: frontmatter name '$fm_name' does not match directory '$name'"
  fi

  fm_desc="$(awk '/^---$/{c++; next} c==1 && /^description:/{sub(/^description:[[:space:]]*/, ""); gsub(/\r/, ""); print; exit}' "$skill_file")"
  if [ -z "$fm_desc" ]; then
    fail "$name/SKILL.md: missing description in frontmatter"
  elif [ "${#fm_desc}" -gt 1024 ]; then
    fail "$name/SKILL.md: description exceeds 1024 characters (${#fm_desc})"
  fi

  if awk '/^---$/{c++; next} c==1 && /^[a-zA-Z0-9_-]+:[[:space:]]+[^"'\''>|].*:[[:space:]]/{print; found=1} END{exit !found}' "$skill_file" >/dev/null 2>&1; then
    fail "$name/SKILL.md: unquoted ': ' inside YAML frontmatter value"
  fi

  lines="$(wc -l < "$skill_file" | tr -d ' ')"
  if [ "$lines" -gt 500 ]; then
    fail "$name/SKILL.md: exceeds 500 lines ($lines)"
  fi
done

# 3. Validate relative Markdown links inside skills/
while IFS= read -r md; do
  md_dir="$(dirname "$md")"
  while IFS= read -r raw_link; do
    link="${raw_link%%#*}"
    [ -z "$link" ] && continue
    case "$link" in
      http://*|https://*|mailto:*|/*) continue ;;
    esac
    if [ ! -e "$md_dir/$link" ]; then
      fail "Broken link in ${md#"$ROOT/"}: $raw_link"
    fi
  done < <(grep -oE '\[[^][]+\]\([^()]+\)' "$md" | sed -E 's/^\[[^][]+\]\(([^()]+)\)$/\1/' || true)
done < <(find "$SKILLS_DIR" -name '*.md' -type f)

if [ "$ERRORS" -gt 0 ]; then
  echo "Validation failed with $ERRORS error(s)." >&2
  exit 1
fi

echo "Validation passed."
