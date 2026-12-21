#!/bin/sh
#
# init.sh — scaffold the sdlc/ artifact tree in a target repository.
#
# Existing files are never overwritten. A path that is a file where a
# directory belongs stops the run.
#
# Usage:
#   sh init.sh [--dry-run | --check] [target-dir]
#
#   --dry-run  report what would be created, write nothing
#   --check    write nothing, exit 1 when the tree is incomplete

set -eu

usage() {
  sed -n '3,12p' "$0" | sed 's/^# \{0,1\}//'
}

main() {
  dry=0
  check=0
  while [ $# -gt 0 ]; do
    case $1 in
      --dry-run) dry=1 ;;
      --check) check=1 ;;
      -h | --help)
        usage
        exit 0
        ;;
      -*)
        printf 'error: unknown option %s\n' "$1" >&2
        exit 2
        ;;
      *) break ;;
    esac
    shift
  done
  if [ "$dry" -eq 1 ] && [ "$check" -eq 1 ]; then
    printf 'error: --dry-run and --check are exclusive\n' >&2
    exit 2
  fi

  root=${1:-.}
  [ -d "$root" ] || {
    printf 'error: %s is not a directory\n' "$root" >&2
    exit 2
  }

  seeded=0
  missing=0
  for dir in intent prd rfc adr ticket spec plan verify observation state; do
    target=$root/sdlc/$dir
    if [ -e "$target" ] && [ ! -d "$target" ]; then
      printf 'error: %s is not a directory\n' "$target" >&2
      exit 1
    fi
    if [ "$dir" = state ]; then marker=.gitignore; else marker=.gitkeep; fi
    if [ "$check" -eq 1 ]; then
      if [ ! -d "$target" ] || [ ! -e "$target/$marker" ]; then
        printf 'missing %s\n' "$target"
        missing=$((missing + 1))
      fi
      continue
    fi
    [ "$dry" -eq 1 ] || mkdir -p "$target"
    if [ ! -e "$target/$marker" ]; then
      seeded=$((seeded + 1))
      if [ "$dry" -eq 1 ]; then
        printf 'would create %s\n' "$target"
      elif [ "$dir" = state ]; then
        printf '*\n!.gitignore\n' > "$target/.gitignore"
        printf 'created %s\n' "$target"
      else
        : > "$target/.gitkeep"
        printf 'created %s\n' "$target"
      fi
    fi
  done
  if [ "$check" -eq 1 ]; then
    if [ "$missing" -ne 0 ]; then
      printf 'sdlc tree incomplete: %s missing\n' "$missing" >&2
      exit 1
    fi
    printf 'sdlc tree complete in %s\n' "$root"
  elif [ "$dry" -eq 1 ]; then
    printf 'dry run: %s would be seeded\n' "$seeded"
  else
    printf 'sdlc tree ready in %s (%s seeded)\n' "$root" "$seeded"
  fi
}

main "$@"
