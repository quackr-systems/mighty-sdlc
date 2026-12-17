#!/bin/sh
#
# install.sh — install the mighty-sdlc commands and skills into your
# agent harness(es).
#
# Copies the phase commands (commands/*.md) and the skills (skills/sdlc-*/)
# into the harness directories that already exist on this machine. It is
# idempotent: running it again overwrites the installed copies with the
# current repo contents and removes explicitly retired commands.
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

set -eu

REPO_DIR="$(CDPATH='' cd -P "$(dirname "$0")" && pwd -P)"
COMMANDS_SRC="$REPO_DIR/commands"
SKILLS_SRC="$REPO_DIR/skills"
RETIRED_COMMANDS="build"

DRY_RUN=0
WANT_ALL=1
WANT_CLAUDE=0
WANT_OPENCODE=0
WANT_PI=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --target)
      WANT_ALL=0
      [ $# -ge 2 ] || {
        echo "error: --target needs a name" >&2
        exit 2
      }
      case "$2" in
        claude) WANT_CLAUDE=1 ;;
        opencode) WANT_OPENCODE=1 ;;
        pi) WANT_PI=1 ;;
        *)
          echo "error: unknown target '$2' (see --help)" >&2
          exit 2
          ;;
      esac
      shift
      ;;
    -h | --help)
      sed -n '3,28p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "error: unknown argument '$1' (see --help)" >&2
      exit 2
      ;;
  esac
  shift
done

# Decide which harnesses to install into.
if [ "$WANT_ALL" -eq 1 ]; then
  if [ -d "$HOME/.claude" ]; then WANT_CLAUDE=1; fi
  if [ -d "$HOME/.config/opencode" ]; then WANT_OPENCODE=1; fi
  if [ -d "$HOME/.pi/agent" ]; then WANT_PI=1; fi
fi

if [ "$WANT_CLAUDE" -eq 0 ] && [ "$WANT_OPENCODE" -eq 0 ] && [ "$WANT_PI" -eq 0 ]; then
  echo "No harnesses found (looked for ~/.claude, ~/.config/opencode, ~/.pi/agent)." >&2
  echo "Use --target <name> to install into a specific harness." >&2
  exit 1
fi

run() { # run <desc> <cmd...>
  desc="$1"
  shift
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '  [dry-run] %s\n' "$desc"
  else
    "$@"
  fi
}

for phase in check install; do
  for name in claude opencode pi; do
    case "$name" in
      claude)
        [ "$WANT_CLAUDE" -eq 1 ] || continue
        cmd_dest="$HOME/.claude/commands"
        skl_dest="$HOME/.claude/skills"
        ;;
      opencode)
        [ "$WANT_OPENCODE" -eq 1 ] || continue
        cmd_dest="$HOME/.config/opencode/commands"
        skl_dest="$HOME/.config/opencode/skills"
        ;;
      pi)
        [ "$WANT_PI" -eq 1 ] || continue
        cmd_dest="$HOME/.pi/agent/prompts"
        skl_dest="$HOME/.pi/agent/skills"
        ;;
    esac
    if [ "$phase" = check ]; then
      if [ -L "$cmd_dest" ]; then
        echo "error: refusing to overwrite symlink: $cmd_dest" >&2
        exit 1
      fi
      if [ -e "$cmd_dest" ] && [ ! -d "$cmd_dest" ]; then
        echo "error: expected directory: $cmd_dest" >&2
        exit 1
      fi
      for f in "$COMMANDS_SRC"/*.md; do
        [ -e "$f" ] || continue
        dest="$cmd_dest/$(basename "$f")"
        if [ -L "$dest" ]; then
          echo "error: refusing to overwrite symlink: $dest" >&2
          exit 1
        fi
        if [ -e "$dest" ] && [ ! -f "$dest" ]; then
          echo "error: refusing to overwrite non-regular file: $dest" >&2
          exit 1
        fi
      done
      for retired in $RETIRED_COMMANDS; do
        dest="$cmd_dest/$retired.md"
        if [ -L "$dest" ]; then
          echo "error: refusing to remove symlink: $dest" >&2
          exit 1
        fi
        if [ -e "$dest" ] && [ ! -f "$dest" ]; then
          echo "error: refusing to remove non-regular file: $dest" >&2
          exit 1
        fi
      done
      if [ -L "$skl_dest" ]; then
        echo "error: refusing to overwrite symlink: $skl_dest" >&2
        exit 1
      fi
      if [ -e "$skl_dest" ] && [ ! -d "$skl_dest" ]; then
        echo "error: expected directory: $skl_dest" >&2
        exit 1
      fi
      for d in "$SKILLS_SRC"/sdlc-*/; do
        [ -d "$d" ] || continue
        d=${d%/}
        find "$d" -exec sh -c '
          source=$1 destination=$2
          shift 2
          for path do
            dest=$destination${path#"$source"}
            if [ -L "$dest" ]; then
              echo "error: refusing to overwrite symlink: $dest" >&2
              exit 1
            fi
            if [ -e "$dest" ]; then
              if [ -d "$path" ] && [ ! -d "$dest" ]; then
                echo "error: expected directory: $dest" >&2
                exit 1
              elif [ -f "$path" ] && [ ! -f "$dest" ]; then
                echo "error: expected regular file: $dest" >&2
                exit 1
              fi
            fi
          done
        ' sh "$d" "$skl_dest/$(basename "$d")" {} +
      done
      continue
    fi
    echo "==> $name"
    echo "    commands -> $cmd_dest"
    echo "    skills   -> $skl_dest"

    run "create destination directories" mkdir -p "$cmd_dest" "$skl_dest"

    for retired in $RETIRED_COMMANDS; do
      dest="$cmd_dest/$retired.md"
      if [ -f "$dest" ]; then
        if [ "$DRY_RUN" -eq 1 ]; then
          printf '  [dry-run] remove retired command %s\n' "$retired.md"
        else
          rm -f "$dest"
          printf '  removed retired command %s\n' "$retired.md"
        fi
      fi
    done

    # TODO(debt): 2026-11-24 installer only removes explicitly retired commands; it never prunes removed or renamed skills. Revisit when either happens.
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
