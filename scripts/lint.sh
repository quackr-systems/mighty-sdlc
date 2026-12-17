#!/bin/sh
set -eu

root=${1:-.}
duplicates='[.. | select(tag == "!!map") | select((keys | length) != (keys | unique | length))] | length == 0'

for file in "$root"/commands/*.md "$root"/skills/*/SKILL.md "$root"/skills/*/*/SKILL.md "$root"/skills/*/*/*/SKILL.md; do
  [ -f "$file" ] || continue
  if ! awk 'NR == 1 { sub(/\r$/, ""); if ($0 != "---") exit 1; next } { sub(/\r$/, ""); if ($0 == "---") { found = 1; exit } } END { if (!found) exit 1 }' "$file"; then
    printf 'FAIL: missing frontmatter delimiters: %s\n' "$file" >&2
    exit 1
  fi
  if ! awk '
    NR == 1 { next }
    { sub(/\r$/, "") }
    $0 == "---" { exit }
    /^description:/ {
      if ($0 ~ /^description:[[:space:]]*$/ || $0 ~ /^description:[[:space:]]*[>|]/) exit 1
      desc = 1
      next
    }
    desc && /^[[:space:]]/ { exit 1 }
    { desc = 0 }
  ' "$file"; then
    printf 'FAIL: frontmatter description must be a single line: %s\n' "$file" >&2
    exit 1
  fi
  if ! yq eval-all --front-matter=extract -e "(tag == \"!!map\") and ($duplicates)" "$file" > /dev/null; then
    printf 'FAIL: invalid frontmatter: %s\n' "$file" >&2
    exit 1
  fi
done

export LINT_YAML_EXPR="$duplicates"
find "$root" \( -type d \( -name .git -o -name .worktrees -o -name node_modules \) -prune \) -o -type f \( -name '*.sh' -o -name '*.json' -o -name '*.yaml' -o -name '*.yml' \) -exec sh -c '
  for file do
    case "$file" in
      *.sh) sh -n "$file" && dash -n "$file" || exit 1 ;;
      *.json)
        if ! grep -q "[^[:space:]]" "$file" || ! yq eval-all -p=json -o=yaml -e "([.] | length == 1) and ($LINT_YAML_EXPR)" "$file" > /dev/null; then
          printf "FAIL: invalid JSON: %s\n" "$file" >&2
          exit 1
        fi
        ;;
      *)
        if ! yq eval-all -p=yaml -o=yaml -e "$LINT_YAML_EXPR" "$file" > /dev/null; then
          printf "FAIL: invalid YAML: %s\n" "$file" >&2
          exit 1
        fi
        ;;
    esac
  done
' sh {} +

if ! make -n -C "$root" help > /dev/null; then
  exit 1
fi
printf '%s\n' 'PASS: syntax checks'
