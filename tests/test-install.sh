#!/bin/sh
set -eu

root=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd -P)
shell=${SDLC_TEST_SHELL:-sh}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sdlc-install.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
count=0

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  cat "$tmp/output" >&2 || :
  exit 1
}

expect() {
  wanted=$1
  shift
  actual=0
  "$@" > "$tmp/output" 2>&1 || actual=$?
  [ "$actual" -eq "$wanted" ] || fail "expected exit $wanted, got $actual: $*"
  count=$((count + 1))
}

for target in claude opencode pi; do
  home="$tmp/$target home"
  case "$target" in
    claude)
      cmd_dir=$home/.claude/commands
      skills=$home/.claude/skills
      ;;
    opencode)
      cmd_dir=$home/.config/opencode/commands
      skills=$home/.config/opencode/skills
      ;;
    pi)
      cmd_dir=$home/.pi/agent/prompts
      skills=$home/.pi/agent/skills
      ;;
  esac
  mkdir -p "$cmd_dir"
  printf 'unrelated content\n' > "$tmp/unrelated"
  printf 'existing command\n' > "$cmd_dir/brainstorm.md"
  ln -s "$tmp/unrelated" "$cmd_dir/verify.md"
  actual=0
  env HOME="$home" "$shell" "$root/install.sh" --target "$target" > "$tmp/output" 2>&1 || actual=$?
  [ "$(cat "$tmp/unrelated")" = 'unrelated content' ] || fail 'symlink target was overwritten'
  [ "$actual" -ne 0 ] || fail 'installer accepted a symlinked command'
  [ -L "$cmd_dir/verify.md" ] || fail 'installer replaced the symlink'
  [ "$(cat "$cmd_dir/brainstorm.md")" = 'existing command' ] || fail 'installer wrote before refusing the symlink'
  count=$((count + 1))

  rm "$cmd_dir/verify.md"
  ln -s "$tmp/missing" "$cmd_dir/verify.md"
  expect 1 env HOME="$home" "$shell" "$root/install.sh" --target "$target"
  [ ! -e "$tmp/missing" ] || fail 'installer created a dangling symlink target'
  [ "$(cat "$cmd_dir/brainstorm.md")" = 'existing command' ] || fail 'installer wrote before refusing a dangling symlink'
  rm "$cmd_dir/verify.md"

  mkdir "$tmp/directory-$target"
  ln -s "$tmp/directory-$target" "$cmd_dir/verify.md"
  expect 1 env HOME="$home" "$shell" "$root/install.sh" --target "$target"
  [ ! -e "$tmp/directory-$target/verify.md" ] || fail 'installer wrote into a symlinked directory'
  rm "$cmd_dir/verify.md"

  mkdir -p "$skills/sdlc-artifacts"
  ln -s "$tmp/unrelated" "$skills/sdlc-artifacts/unrelated-extra"
  expect 0 env HOME="$home" "$shell" "$root/install.sh" --target "$target" --dry-run
  [ "$(cat "$cmd_dir/brainstorm.md")" = 'existing command' ] || fail 'dry run overwrote a command'
  expect 0 env HOME="$home" "$shell" "$root/install.sh" --target "$target"
  cmp "$root/commands/brainstorm.md" "$cmd_dir/brainstorm.md" || fail 'regular command was not updated'
  [ -L "$skills/sdlc-artifacts/unrelated-extra" ] || fail 'installer changed an unrelated extra symlink'
  [ "$(cat "$tmp/unrelated")" = 'unrelated content' ] || fail 'installer changed an unrelated extra symlink target'
  for file in SKILL.md references/contract.psv scripts/validate.sh; do
    cmp "$root/skills/sdlc-artifacts/$file" "$skills/sdlc-artifacts/$file" || fail "regular skill file was not installed: $file"
  done
  printf 'old skill\n' > "$skills/sdlc-artifacts/SKILL.md"
  expect 0 env HOME="$home" "$shell" "$root/install.sh" --target "$target"
  cmp "$root/skills/sdlc-artifacts/SKILL.md" "$skills/sdlc-artifacts/SKILL.md" || fail 'regular skill was not updated'
  printf 'stale command\n' > "$cmd_dir/build.md"
  expect 0 env HOME="$home" "$shell" "$root/install.sh" --target "$target" --dry-run
  grep -F '[dry-run] remove retired command build.md' "$tmp/output" > /dev/null || fail 'missing dry-run removal message'
  [ -f "$cmd_dir/build.md" ] || fail 'dry run removed retired command'
  expect 0 env HOME="$home" "$shell" "$root/install.sh" --target "$target"
  grep -F 'removed retired command build.md' "$tmp/output" > /dev/null || fail 'missing removal message'
  [ ! -e "$cmd_dir/build.md" ] || fail 'retired command was not removed'
done

for target in claude opencode pi; do
  for kind in symlink dangling-symlink directory; do
    home="$tmp/retired-$target-$kind"
    case "$target" in
      claude) cmd_dir=$home/.claude/commands ;;
      opencode) cmd_dir=$home/.config/opencode/commands ;;
      pi) cmd_dir=$home/.pi/agent/prompts ;;
    esac
    mkdir -p "$cmd_dir"
    printf 'existing command\n' > "$cmd_dir/brainstorm.md"
    sentinel="$tmp/retired-sentinel-$target-$kind"
    printf 'unrelated content\n' > "$sentinel"
    case "$kind" in
      symlink) ln -s "$sentinel" "$cmd_dir/build.md" ;;
      dangling-symlink) ln -s "$tmp/missing-retired-$target-$kind" "$cmd_dir/build.md" ;;
      directory) mkdir "$cmd_dir/build.md" ;;
    esac
    for mode in dry-run install; do
      actual=0
      if [ "$mode" = dry-run ]; then
        env HOME="$home" "$shell" "$root/install.sh" --target "$target" --dry-run > "$tmp/output" 2>&1 || actual=$?
      else
        env HOME="$home" "$shell" "$root/install.sh" --target "$target" > "$tmp/output" 2>&1 || actual=$?
      fi
      case "$kind" in
        symlink | dangling-symlink) expected="error: refusing to remove symlink: $cmd_dir/build.md" ;;
        directory) expected="error: refusing to remove non-regular file: $cmd_dir/build.md" ;;
      esac
      if [ "$actual" -eq 0 ] || ! grep -F "$expected" "$tmp/output" > /dev/null \
        || [ "$(cat "$cmd_dir/brainstorm.md")" != 'existing command' ] \
        || [ "$(cat "$sentinel")" != 'unrelated content' ]; then
        fail "$target $kind $mode retired command refusal failed"
      fi
      if [ "$kind" = symlink ] && [ ! -L "$cmd_dir/build.md" ]; then
        fail 'installer removed a symlinked retired command'
      fi
      if [ "$kind" = dangling-symlink ] && { [ ! -L "$cmd_dir/build.md" ] || [ -e "$tmp/missing-retired-$target-$kind" ]; }; then
        fail 'installer removed a dangling retired symlink or created its target'
      fi
      if [ "$kind" = directory ] && [ ! -d "$cmd_dir/build.md" ]; then
        fail 'installer removed a retired command directory'
      fi
      count=$((count + 1))
    done
  done
done

command_failures=0
for target in claude opencode pi; do
  for kind in directory nested-symlink fifo; do
    home="$tmp/command-$target-$kind"
    case "$target" in
      claude) cmd_dir=$home/.claude/commands ;;
      opencode) cmd_dir=$home/.config/opencode/commands ;;
      pi) cmd_dir=$home/.pi/agent/prompts ;;
    esac
    mkdir -p "$cmd_dir"
    printf 'existing command\n' > "$cmd_dir/brainstorm.md"
    sentinel="$tmp/sentinel-$target-$kind"
    printf 'unrelated content\n' > "$sentinel"
    case "$kind" in
      directory) mkdir "$cmd_dir/verify.md" ;;
      nested-symlink)
        mkdir "$cmd_dir/verify.md"
        ln -s "$sentinel" "$cmd_dir/verify.md/verify.md"
        ;;
      fifo) mkfifo "$cmd_dir/verify.md" ;;
    esac
    for mode in dry-run install; do
      [ "$kind" != fifo ] || [ "$mode" != install ] || continue
      actual=0
      if [ "$mode" = dry-run ]; then
        env HOME="$home" "$shell" "$root/install.sh" --target "$target" --dry-run > "$tmp/output" 2>&1 || actual=$?
      else
        env HOME="$home" "$shell" "$root/install.sh" --target "$target" > "$tmp/output" 2>&1 || actual=$?
      fi
      if [ "$actual" -eq 0 ] || [ "$(cat "$cmd_dir/brainstorm.md")" != 'existing command' ] \
        || [ "$(cat "$sentinel")" != 'unrelated content' ] \
        || ! grep -F "error: refusing to overwrite non-regular file: $cmd_dir/verify.md" "$tmp/output" > /dev/null; then
        printf 'FAIL: %s %s %s command destination was not refused before writes\n' "$target" "$kind" "$mode" >&2
        command_failures=$((command_failures + 1))
      fi
      count=$((count + 1))
    done
  done
done

home="$tmp/multiple non-regular command targets"
mkdir -p "$home/.claude/commands" "$home/.config/opencode/commands/verify.md"
printf 'existing command\n' > "$home/.claude/commands/brainstorm.md"
printf 'unrelated content\n' > "$tmp/multiple-command-sentinel"
ln -s "$tmp/multiple-command-sentinel" "$home/.config/opencode/commands/verify.md/verify.md"
actual=0
env HOME="$home" "$shell" "$root/install.sh" --target claude --target opencode > "$tmp/output" 2>&1 || actual=$?
if [ "$actual" -eq 0 ] || [ "$(cat "$home/.claude/commands/brainstorm.md")" != 'existing command' ] \
  || [ "$(cat "$tmp/multiple-command-sentinel")" != 'unrelated content' ] || [ -e "$home/.claude/skills" ]; then
  printf '%s\n' 'FAIL: later non-regular command destination was not refused before earlier target writes' >&2
  command_failures=$((command_failures + 1))
fi
count=$((count + 1))
[ "$command_failures" -eq 0 ] || exit 1

type_failures=0
for kind in command-root skill-root skill-file skill-dir skill-subdir; do
  for mode in dry-run install; do
    home="$tmp/type-$kind-$mode"
    earlier=$home/.claude
    later=$home/.config/opencode
    mkdir -p "$earlier/commands" "$later"
    printf 'earlier command\n' > "$earlier/commands/brainstorm.md"
    case "$kind" in
      command-root)
        bad=$later/commands
        printf 'existing root\n' > "$bad"
        ;;
      *)
        mkdir "$later/commands"
        printf 'later command\n' > "$later/commands/brainstorm.md"
        case "$kind" in
          skill-root) bad=$later/skills ;;
          skill-file) bad=$later/skills/sdlc-artifacts/SKILL.md ;;
          skill-dir) bad=$later/skills/sdlc-artifacts ;;
          skill-subdir) bad=$later/skills/sdlc-artifacts/references ;;
        esac
        mkdir -p "$(dirname "$bad")"
        if [ "$kind" = skill-file ]; then
          mkdir "$bad"
        else
          printf 'existing destination\n' > "$bad"
        fi
        ;;
    esac
    actual=0
    if [ "$mode" = dry-run ]; then
      env HOME="$home" "$shell" "$root/install.sh" --target claude --target opencode --dry-run > "$tmp/output" 2>&1 || actual=$?
    else
      env HOME="$home" "$shell" "$root/install.sh" --target claude --target opencode > "$tmp/output" 2>&1 || actual=$?
    fi
    case "$kind" in
      skill-file) error="error: expected regular file: $bad" ;;
      *) error="error: expected directory: $bad" ;;
    esac
    if [ "$actual" -eq 0 ] || [ "$(cat "$earlier/commands/brainstorm.md")" != 'earlier command' ] \
      || [ -e "$earlier/skills" ] || ! grep -F "$error" "$tmp/output" > /dev/null; then
      printf 'FAIL: %s %s type mismatch was not refused before earlier target writes\n' "$kind" "$mode" >&2
      type_failures=$((type_failures + 1))
    fi
    if [ "$kind" != command-root ] && [ "$(cat "$later/commands/brainstorm.md")" != 'later command' ]; then
      printf 'FAIL: %s %s type mismatch was not refused before later target commands\n' "$kind" "$mode" >&2
      type_failures=$((type_failures + 1))
    fi
    case "$kind" in
      command-root) [ "$(cat "$bad")" = 'existing root' ] || fail 'command root was changed' ;;
      skill-file) [ -d "$bad" ] || fail 'skill file destination directory was changed' ;;
      *) [ "$(cat "$bad")" = 'existing destination' ] || fail 'skill destination was changed' ;;
    esac
    count=$((count + 1))
  done
done
[ "$type_failures" -eq 0 ] || exit 1

home="$tmp/symlinked harness ancestor"
mkdir -p "$home" "$tmp/ancestor-target/commands"
ln -s "$tmp/ancestor-target" "$home/.claude"
printf 'existing command\n' > "$tmp/ancestor-target/commands/brainstorm.md"
expect 0 env HOME="$home" "$shell" "$root/install.sh" --target claude --dry-run
[ "$(cat "$tmp/ancestor-target/commands/brainstorm.md")" = 'existing command' ] || fail 'dry run wrote through a symlinked harness ancestor'
expect 0 env HOME="$home" "$shell" "$root/install.sh" --target claude
cmp "$root/commands/brainstorm.md" "$tmp/ancestor-target/commands/brainstorm.md" || fail 'symlinked harness ancestor prevented an ordinary update'

root_failures=0
for target in claude opencode pi; do
  for kind in existing dangling; do
    home="$tmp/command-root-$target-$kind"
    outside="$tmp/command-root-outside-$target-$kind"
    case "$target" in
      claude)
        base=$home/.claude
        cmd_dir=$base/commands
        ;;
      opencode)
        base=$home/.config/opencode
        cmd_dir=$base/commands
        ;;
      pi)
        base=$home/.pi/agent
        cmd_dir=$base/prompts
        ;;
    esac
    mkdir -p "$base/skills/sdlc-artifacts"
    printf 'existing skill\n' > "$base/skills/sdlc-artifacts/SKILL.md"
    if [ "$kind" = existing ]; then
      mkdir -p "$outside"
      printf 'unrelated content\n' > "$outside/brainstorm.md"
    fi
    ln -s "$outside" "$cmd_dir"
    actual=0
    env HOME="$home" "$shell" "$root/install.sh" --target "$target" > "$tmp/output" 2>&1 || actual=$?
    if [ "$actual" -eq 0 ] || [ ! -L "$cmd_dir" ] || [ "$(cat "$base/skills/sdlc-artifacts/SKILL.md")" != 'existing skill' ] \
      || ! grep -F "error: refusing to overwrite symlink: $cmd_dir" "$tmp/output" > /dev/null; then
      printf 'FAIL: %s %s command root was not refused before writes\n' "$target" "$kind" >&2
      root_failures=$((root_failures + 1))
    fi
    if [ "$kind" = existing ]; then
      if [ "$(cat "$outside/brainstorm.md")" != 'unrelated content' ] || [ -e "$outside/design.md" ]; then
        printf 'FAIL: %s command root redirected writes\n' "$target" >&2
        root_failures=$((root_failures + 1))
      fi
    elif [ -e "$outside" ]; then
      printf 'FAIL: %s dangling command root target was created\n' "$target" >&2
      root_failures=$((root_failures + 1))
    fi
    count=$((count + 1))
  done
done

for kind in existing dangling; do
  home="$tmp/multiple command root targets $kind"
  outside="$tmp/multiple command root outside $kind"
  mkdir -p "$home/.claude/commands" "$home/.config/opencode"
  printf 'existing command\n' > "$home/.claude/commands/brainstorm.md"
  if [ "$kind" = existing ]; then
    mkdir "$outside"
    printf 'unrelated content\n' > "$outside/brainstorm.md"
  fi
  ln -s "$outside" "$home/.config/opencode/commands"
  actual=0
  env HOME="$home" "$shell" "$root/install.sh" --target claude --target opencode > "$tmp/output" 2>&1 || actual=$?
  if [ "$actual" -eq 0 ] || [ "$(cat "$home/.claude/commands/brainstorm.md")" != 'existing command' ] \
    || [ ! -L "$home/.config/opencode/commands" ] || [ -e "$home/.claude/skills" ]; then
    printf 'FAIL: later %s command root symlink was not refused before earlier target writes\n' "$kind" >&2
    root_failures=$((root_failures + 1))
  fi
  if [ "$kind" = existing ] && [ "$(cat "$outside/brainstorm.md")" != 'unrelated content' ]; then
    printf '%s\n' 'FAIL: later command root redirected writes' >&2
    root_failures=$((root_failures + 1))
  fi
done
[ "$root_failures" -eq 0 ] || exit 1

skill_failures=0
for target in claude opencode pi; do
  for kind in skill-root dangling-root skill-dir skill-file dangling-file references-dir references-file scripts-dir scripts-file; do
    home="$tmp/skill-$target-$kind"
    outside="$tmp/outside-$target-$kind"
    case "$target" in
      claude) base=$home/.claude ;;
      opencode) base=$home/.config/opencode ;;
      pi) base=$home/.pi/agent ;;
    esac
    case "$target" in
      pi) cmd_dir=$base/prompts ;;
      *) cmd_dir=$base/commands ;;
    esac
    skill_dir=$base/skills/sdlc-artifacts
    mkdir -p "$cmd_dir" "$outside"
    printf 'existing command\n' > "$cmd_dir/brainstorm.md"
    case "$kind" in
      skill-root)
        link=$base/skills
        sentinel=$outside/sdlc-artifacts/SKILL.md
        ;;
      dangling-root)
        link=$base/skills
        sentinel=$outside/missing
        ;;
      skill-dir)
        link=$skill_dir
        sentinel=$outside/SKILL.md
        ;;
      skill-file)
        link=$skill_dir/SKILL.md
        sentinel=$outside/file
        ;;
      dangling-file)
        link=$skill_dir/SKILL.md
        sentinel=$outside/missing
        ;;
      references-dir)
        link=$skill_dir/references
        sentinel=$outside/contract.psv
        ;;
      references-file)
        link=$skill_dir/references/contract.psv
        sentinel=$outside/file
        ;;
      scripts-dir)
        link=$skill_dir/scripts
        sentinel=$outside/validate.sh
        ;;
      scripts-file)
        link=$skill_dir/scripts/validate.sh
        sentinel=$outside/file
        ;;
    esac
    mkdir -p "$(dirname "$link")"
    case "$kind" in
      dangling-*) ;;
      *)
        mkdir -p "$(dirname "$sentinel")"
        printf 'unrelated content\n' > "$sentinel"
        ;;
    esac
    case "$kind" in
      skill-root | *-dir) ln -s "$outside" "$link" ;;
      *) ln -s "$sentinel" "$link" ;;
    esac
    actual=0
    env HOME="$home" "$shell" "$root/install.sh" --target "$target" > "$tmp/output" 2>&1 || actual=$?
    if [ "$actual" -eq 0 ] || [ ! -L "$link" ] || [ "$(cat "$cmd_dir/brainstorm.md")" != 'existing command' ]; then
      printf 'FAIL: %s %s was not refused before writes\n' "$target" "$kind" >&2
      skill_failures=$((skill_failures + 1))
    fi
    case "$kind" in
      dangling-*)
        [ ! -e "$sentinel" ] || {
          printf 'FAIL: %s %s created target\n' "$target" "$kind" >&2
          skill_failures=$((skill_failures + 1))
        }
        ;;
      *)
        [ "$(cat "$sentinel")" = 'unrelated content' ] || {
          printf 'FAIL: %s %s overwrote target\n' "$target" "$kind" >&2
          skill_failures=$((skill_failures + 1))
        }
        ;;
    esac
    count=$((count + 1))
  done
done

home="$tmp/multiple skill targets"
mkdir -p "$home/.claude/commands" "$home/.config/opencode/skills/sdlc-artifacts"
printf 'existing command\n' > "$home/.claude/commands/brainstorm.md"
printf 'unrelated content\n' > "$tmp/multiple-skill-sentinel"
ln -s "$tmp/multiple-skill-sentinel" "$home/.config/opencode/skills/sdlc-artifacts/SKILL.md"
actual=0
env HOME="$home" "$shell" "$root/install.sh" --target claude --target opencode > "$tmp/output" 2>&1 || actual=$?
if [ "$actual" -eq 0 ] || [ "$(cat "$home/.claude/commands/brainstorm.md")" != 'existing command' ] \
  || [ ! -L "$home/.config/opencode/skills/sdlc-artifacts/SKILL.md" ] || [ "$(cat "$tmp/multiple-skill-sentinel")" != 'unrelated content' ]; then
  printf '%s\n' 'FAIL: later skill symlink was not refused before earlier target writes' >&2
  skill_failures=$((skill_failures + 1))
fi
[ "$skill_failures" -eq 0 ] || exit 1

home="$tmp/multiple targets"
mkdir -p "$home/.claude/commands" "$home/.config/opencode/commands"
printf 'existing command\n' > "$home/.claude/commands/brainstorm.md"
ln -s "$tmp/unrelated" "$home/.config/opencode/commands/verify.md"
expect 1 env HOME="$home" "$shell" "$root/install.sh" --target claude --target opencode
[ "$(cat "$home/.claude/commands/brainstorm.md")" = 'existing command' ] || fail 'installer wrote to an earlier target before refusing the symlink'

home="$tmp/dry run"
mkdir -p "$home"
expect 0 env HOME="$home" "$shell" "$root/install.sh" --target pi --dry-run
[ ! -e "$home/.pi" ] || fail 'dry run created installation files'

printf 'PASS: %s installer checks using %s\n' "$count" "$shell"
