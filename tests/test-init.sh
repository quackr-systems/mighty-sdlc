#!/bin/sh
set -eu

root=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd -P)
target=$root/skills/sdlc-init/scripts/init.sh
shell=${SDLC_TEST_SHELL:-sh}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sdlc-init.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
count=0

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  cat "$tmp/output" >&2 || :
  exit 1
}

expect() { # expect <exit> <command...>
  wanted=$1
  shift
  actual=0
  "$@" > "$tmp/output" 2>&1 || actual=$?
  [ "$actual" -eq "$wanted" ] || fail "expected exit $wanted, got $actual: $*"
  count=$((count + 1))
}

tree() { # tree <root>
  for dir in intent prd rfc adr ticket spec plan verify observation; do
    [ -d "$1/sdlc/$dir" ] && [ -f "$1/sdlc/$dir/.gitkeep" ] || fail "incomplete $1/sdlc/$dir"
  done
  [ -d "$1/sdlc/state" ] && [ -f "$1/sdlc/state/.gitignore" ] || fail "incomplete $1/sdlc/state"
  count=$((count + 1))
}

mkdir -p "$tmp/repo" "$tmp/empty" "$tmp/conflict/sdlc"
printf 'x\n' > "$tmp/conflict/sdlc/intent"

expect 0 "$shell" "$target" "$tmp/repo"
tree "$tmp/repo"
grep -Fq '(10 seeded)' "$tmp/output" || fail 'seed count is not 10'
count=$((count + 1))
expect 0 test ! -e "$tmp/repo/sdlc/state/.gitkeep"
expect 0 grep -Fxq '*' "$tmp/repo/sdlc/state/.gitignore"
expect 0 grep -Fxq '!.gitignore' "$tmp/repo/sdlc/state/.gitignore"
printf 'custom-rule\n' >> "$tmp/repo/sdlc/state/.gitignore"
expect 0 "$shell" "$target" "$tmp/repo"
grep -Fq '(0 seeded)' "$tmp/output" || fail 're-run seeded again'
grep -Fxq 'custom-rule' "$tmp/repo/sdlc/state/.gitignore" || fail 're-run overwrote state ignore file'
count=$((count + 1))

expect 0 "$shell" "$target" --dry-run "$tmp/empty"
[ ! -e "$tmp/empty/sdlc" ] || fail 'dry run created sdlc/'
count=$((count + 1))

expect 0 "$shell" "$target" --check "$tmp/repo"
expect 1 "$shell" "$target" --check "$tmp/empty"

expect 1 "$shell" "$target" "$tmp/conflict"
[ ! -e "$tmp/conflict/sdlc/prd" ] || fail 'conflict run touched later directories'
count=$((count + 1))

expect 2 "$shell" "$target" --nope
expect 2 "$shell" "$target" "$tmp/nope"
expect 2 "$shell" "$target" --dry-run --check "$tmp/repo"

printf 'PASS: %s sdlc-init checks\n' "$count"
