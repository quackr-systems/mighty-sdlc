#!/bin/sh
set -eu

root=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sdlc-lint.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
repo="$tmp/repo with spaces"
mkdir -p "$repo/skills/example" "$repo/.github/workflows" "$repo/node_modules"
printf 'help:\n\t@true\n' > "$repo/Makefile"
printf '%s\n' '---' 'name: example' 'description: Example' '---' '# Skill' > "$repo/skills/example/SKILL.md"
printf '%s\n' 'name: Workflow' > "$repo/.github/workflows/test.yml"
printf '%s\n' '{"valid": true}' > "$repo/config.json"
printf '%s\n' '#!/bin/sh' 'printf "%s\n" ok' > "$repo/example.sh"
printf '%s\n' '{invalid' > "$repo/node_modules/ignored.json"

expect() {
  wanted=$1
  shift
  actual=0
  "$@" > "$tmp/output" 2>&1 || actual=$?
  if [ "$actual" -ne "$wanted" ]; then
    printf 'FAIL: expected exit %s, got %s: %s\n' "$wanted" "$actual" "$*" >&2
    cat "$tmp/output" >&2
    exit 1
  fi
}

lint() { sh "$root/scripts/lint.sh" "$repo"; }
expect 0 lint
printf '%s\n' '---' 'name: example' 'description: >' '  Multi-line description.' '---' '# Skill' > "$repo/skills/example/SKILL.md"
expect 1 lint
printf '%s\n' '---' 'name: example' 'description: Example' '  continued' '---' '# Skill' > "$repo/skills/example/SKILL.md"
expect 1 lint
printf '%s\n' '---' 'name: example' 'description: Example' '---' '# Skill' > "$repo/skills/example/SKILL.md"
printf '%s\n' '---' 'name: example' 'description: Build ticket: spec' '---' '# Skill' > "$repo/skills/example/SKILL.md"
expect 1 lint
printf '%s\n' '---' 'name: example' 'description: Example' > "$repo/skills/example/SKILL.md"
expect 1 lint
printf '%s\n' '---' 'name: example' 'description: one' 'description: two' '---' '# Skill' > "$repo/skills/example/SKILL.md"
expect 1 lint
printf '%s\n' '---' 'name: example' 'metadata:' '  key: one' '  key: two' '---' '# Skill' > "$repo/skills/example/SKILL.md"
expect 1 lint
printf '%s\n' '---' 'name: example' '- not a mapping' '---' '# Skill' > "$repo/skills/example/SKILL.md"
expect 1 lint
printf '%s\n' '---' 'name: example' 'description: Example' '---' '# Skill' > "$repo/skills/example/SKILL.md"
printf '%s\n' 'name: Workflow: invalid' > "$repo/.github/workflows/test.yml"
expect 1 lint
printf '%s\n' 'name: one' 'name: two' '---' 'name: valid' > "$repo/.github/workflows/test.yml"
expect 1 lint
if ! grep -F "$repo/.github/workflows/test.yml" "$tmp/output" > /dev/null; then
  printf '%s\n' 'FAIL: YAML error did not name the file' >&2
  exit 1
fi
printf '%s\n' 'name: Workflow' > "$repo/.github/workflows/test.yml"
printf '%s\n' '{"invalid": }' > "$repo/config.json"
expect 1 lint
printf '%s\n' '{"one": 1} {"two": 2}' > "$repo/config.json"
expect 1 lint
printf '   \n' > "$repo/config.json"
expect 1 lint
if ! grep -F "$repo/config.json" "$tmp/output" > /dev/null; then
  printf '%s\n' 'FAIL: JSON error did not name the file' >&2
  exit 1
fi
printf '%s\n' '{"valid": true}' > "$repo/config.json"
printf '%s\n' '#!/bin/sh' 'if then' > "$repo/example.sh"
expect 1 lint
printf '%s\n' '#!/bin/sh' 'function f() { :; }' > "$repo/example.sh"
expect 1 lint
printf '%s\n' '#!/bin/sh' 'printf "%s\n" ok' > "$repo/example.sh"
printf '%s\n' 'not a makefile' > "$repo/Makefile"
expect 1 lint
printf '%s\n' 'PASS: lint syntax checks'
