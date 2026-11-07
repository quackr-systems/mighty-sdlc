#!/usr/bin/env bash
#
# install.sh — install the ai-native-sdlc commands and skills into your
# agent harness(es).
#
# Copies the phase commands (commands/*.md) and the skills (skills/sdlc-*/)
# into the harness directories that already exist on this machine. It is
# idempotent: running it again overwrites the installed copies with the
# current repo contents.
#
# Usage:
#   ./install.sh                 # install into every harness found
#   ./install.sh --dry-run       # show what would be copied, change nothing
#   ./install.sh --target pi     # install into one or more harnesses only
#   ./install.sh --target claude --target opencode
#
# Harnesses and their locations:
#   claude    commands -> ~/.claude/commands/        skills -> ~/.claude/skills/
#   opencode  commands -> ~/.config/opencode/commands/  skills -> ~/.config/opencode/skills/
#   pi        commands -> ~/.pi/agent/prompts/       skills -> ~/.pi/agent/skills/
#
# A harness is "found" when its base directory already exists. --target
# forces a harness regardless, creating its directories as needed.
#
# The skills CLI (npx skills) is an alternative for discovery and updates;
# this script is the offline, self-contained path that also installs the
# commands (which the skills CLI does not manage).

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMANDS_SRC="$REPO_DIR/commands"
SKILLS_SRC="$REPO_DIR/skills"

DRY_RUN=0
WANT_ALL=1
declare -a TARGETS=()

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)   DRY_RUN=1 ;;
    --target)    WANT_ALL=0; [ $# -ge 2 ] || { echo "error: --target needs a name" >&2; exit 2; }
                 TARGETS+=("$2"); shift ;;
    -h|--help)
      sed -n '3,28p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "error: unknown argument '$1' (see --help)" >&2; exit 2 ;;
  esac
  shift
done

# name -> command dir -> skill dir
declare -A CMD_DIR=(
  [claude]="$HOME/.claude/commands"
  [opencode]="$HOME/.config/opencode/commands"
  [pi]="$HOME/.pi/agent/prompts"
)
declare -A SKL_DIR=(
  [claude]="$HOME/.claude/skills"
  [opencode]="$HOME/.config/opencode/skills"
  [pi]="$HOME/.pi/agent/skills"
)

# Decide which harnesses to install into.
declare -a TO_INSTALL=()
if [ "$WANT_ALL" -eq 1 ]; then
  for name in claude opencode pi; do
    base="$(dirname "${CMD_DIR[$name]}")"
    if [ -d "$base" ]; then TO_INSTALL+=("$name"); fi
  done
else
  for name in "${TARGETS[@]}"; do
    case "$name" in claude|opencode|pi) ;; *) echo "error: unknown target '$name'" >&2; exit 2 ;; esac
    TO_INSTALL+=("$name")
  done
fi

if [ "${#TO_INSTALL[@]}" -eq 0 ]; then
  echo "No harnesses found (looked for ~/.claude, ~/.config/opencode, ~/.pi)." >&2
  echo "Use --target <name> to install into a specific harness." >&2
  exit 1
fi

run() {  # run <desc> <cmd...>
  local desc="$1"; shift
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '  [dry-run] %s\n' "$desc"
  else
    "$@"
  fi
}

for name in "${TO_INSTALL[@]}"; do
  cmd_dest="${CMD_DIR[$name]}"
  skl_dest="${SKL_DIR[$name]}"
  echo "==> $name"
  echo "    commands -> $cmd_dest"
  echo "    skills   -> $skl_dest"

  # Commands: copy every commands/*.md into the harness command dir.
  for f in "$COMMANDS_SRC"/*.md; do
    [ -e "$f" ] || continue
    base="$(basename "$f")"
    run "copy command $base" cp -f "$f" "$cmd_dest/$base"
  done

  # Skills: copy each skills/sdlc-*/ directory (with references/) into the
  # harness skill dir.
  for d in "$SKILLS_SRC"/sdlc-*/; do
    [ -d "$d" ] || continue
    base="$(basename "$d")"
    if [ "$DRY_RUN" -eq 1 ]; then
      printf '  [dry-run] copy skill  %s\n' "$base"
    else
      mkdir -p "$skl_dest/$base"
      cp -Rf "$d/." "$skl_dest/$base/"
    fi
  done
done

if [ "$DRY_RUN" -eq 1 ]; then
  echo
  echo "Dry run complete — nothing was copied. Re-run without --dry-run to install."
else
  echo
  echo "Done."
  echo
  echo "Notes:"
  echo "  - Skills are discovered automatically from their <dir>/SKILL.md."
  echo "  - Pi: run /reload in an active session to pick up new prompts/skills."
  echo "  - To update later, re-run this script from the repo."
fi
