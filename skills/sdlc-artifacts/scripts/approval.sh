#!/bin/sh

if [ "$#" -lt 3 ]; then
  printf '%s\n' 'usage: approval.sh <make|check> <human|machine> <path> [--run ID] [--actor NAME] [--decision DECISION]' >&2
  exit 2
fi
action=$1
kind=$2
artifact_path=$3
shift 3
run=
actor=
decision=approved
decision_set=0
while [ "$#" -gt 0 ]; do
  if [ "$#" -lt 2 ]; then
    printf '%s\n' 'approval error: option requires a value' >&2
    exit 2
  fi
  case $1 in
    --run) run=$2 ;;
    --actor) actor=$2 ;;
    --decision)
      decision=$2
      decision_set=1
      ;;
    *)
      printf 'approval error: unknown option: %s\n' "$1" >&2
      exit 2
      ;;
  esac
  shift 2
done
case $action in make | check) ;; *)
  printf '%s\n' 'approval error: invalid action' >&2
  exit 2
  ;;
esac
case $kind in human | machine) ;; *)
  printf '%s\n' 'approval error: invalid approval type' >&2
  exit 2
  ;;
esac
case $decision in approved | rejected | superseded) ;; *)
  printf '%s\n' 'approval error: invalid decision' >&2
  exit 2
  ;;
esac
if [ "$action" = check ] && [ "$decision_set" -eq 1 ]; then
  printf '%s\n' 'approval error: --decision applies only to make' >&2
  exit 2
fi
case $run in *[!A-Za-z0-9._-]* | [!A-Za-z0-9]*)
  printf '%s\n' 'approval error: invalid run ID' >&2
  exit 2
  ;;
esac
if [ "$action" = make ] && { [ -z "$run" ] || [ -z "$actor" ]; }; then
  printf '%s\n' 'approval error: make requires --run and --actor' >&2
  exit 2
fi
if [ -n "$actor" ]; then
  case $actor in *[![:space:]]*) ;; *)
    printf '%s\n' 'approval error: actor must not be blank' >&2
    exit 2
    ;;
  esac
fi
case $actor in *'|'* | *'
'*)
  printf '%s\n' 'approval error: actor contains a separator or newline' >&2
  exit 2
  ;;
esac
if ! command -v git > /dev/null 2>&1 || ! command -v awk > /dev/null 2>&1; then
  printf '%s\n' 'approval error: git and awk are required' >&2
  exit 2
fi
root=$(git rev-parse --show-toplevel 2> /dev/null) || {
  printf '%s\n' 'approval error: not in a git repository' >&2
  exit 2
}
root=$(CDPATH='' cd -P "$root" && pwd -P) || exit 2
case $artifact_path in /*) absolute=$artifact_path ;; *) absolute=$PWD/$artifact_path ;; esac
parent=${absolute%/*}
[ -n "$parent" ] || parent=/
base=${absolute##*/}
case $base in '' | . | ..)
  printf '%s\n' 'approval error: artifact must be a regular file' >&2
  exit 2
  ;;
esac
if [ "$action" = make ]; then
  parent=$(CDPATH='' cd -P "$parent" && pwd -P) || {
    printf '%s\n' 'approval error: artifact directory unavailable' >&2
    exit 2
  }
else
  # Resolve existing directories physically, while retaining missing components.
  remaining=${parent#/}
  parent=/
  while [ -n "$remaining" ]; do
    component=${remaining%%/*}
    case $remaining in */*) remaining=${remaining#*/} ;; *) remaining= ;; esac
    case $component in
      '' | .) continue ;;
      ..)
        parent=${parent%/*}
        [ -n "$parent" ] || parent=/
        continue
        ;;
    esac
    candidate=${parent%/}/$component
    if [ -d "$candidate" ]; then
      parent=$(CDPATH='' cd -P "$candidate" && pwd -P) || exit 2
    elif [ -L "$candidate" ] || ls -d "$candidate" > /dev/null 2>&1; then
      printf '%s\n' 'approval error: artifact directory unavailable' >&2
      exit 2
    else
      parent=$candidate
    fi
  done
fi
absolute=$parent/$base
if [ -L "$absolute" ] || { [ ! -f "$absolute" ] && { [ "$action" = make ] || ls -d "$absolute" > /dev/null 2>&1; }; }; then
  printf '%s\n' 'approval error: artifact must be a regular file' >&2
  exit 2
fi
case $absolute in "$root"/*) relative=${absolute#"$root"/} ;; *)
  printf '%s\n' 'approval error: artifact is outside the repository' >&2
  exit 2
  ;;
esac
case $relative in *'|'* | *'
'*)
  printf '%s\n' 'approval error: artifact path contains a separator or newline' >&2
  exit 2
  ;;
esac

if [ "$action" = make ]; then
  object=$(git -C "$root" rev-parse --verify ":$relative" 2> /dev/null) || {
    printf '%s\n' 'FAIL: stage the exact approved artifact before creating its trailer'
    exit 1
  }
  printf 'SDLC-Approval: %s|%s|%s|%s|%s|%s\n' "$kind" "$run" "$object" "$actor" "$decision" "$relative"
  exit 0
fi

object=$(git -C "$root" rev-parse --verify "HEAD:$relative" 2> /dev/null) || {
  printf 'FAIL: artifact is not committed at HEAD: %s\n' "$relative"
  exit 1
}
entry=$(git -C "$root" --literal-pathspecs ls-tree HEAD -- "$relative") || {
  printf '%s\n' 'approval error: cannot inspect artifact at HEAD' >&2
  exit 2
}
case $entry in
  '100644 blob '* | '100755 blob '*) ;;
  *)
    printf '%s\n' 'approval error: artifact at HEAD must be a regular file' >&2
    exit 2
    ;;
esac
commits=$(git -C "$root" log --format=%H --fixed-strings -i --all-match --grep='SDLC-Approval:' --grep="$relative" HEAD) || {
  printf '%s\n' 'approval error: git log failed' >&2
  exit 2
}
script_dir=$(CDPATH='' cd -P "$(dirname "$0")" && pwd -P) || exit 2
if [ ! -r "$script_dir/approval.awk" ]; then
  printf '%s\n' 'approval error: trailer parser unavailable' >&2
  exit 2
fi
SDLC_PATH=$relative SDLC_KIND=$kind SDLC_RUN=$run SDLC_ACTOR=$actor SDLC_OBJECT=$object
export SDLC_PATH SDLC_KIND SDLC_RUN SDLC_ACTOR SDLC_OBJECT
LC_ALL=C
export LC_ALL
while IFS= read -r commit; do
  [ -n "$commit" ] || continue
  message=$(git -C "$root" show -s --format=%B "$commit") || {
    printf '%s\n' 'approval error: git show failed' >&2
    exit 2
  }
  trailers=$(printf '%s\n' "$message" | git -C "$root" interpret-trailers --parse) || {
    printf '%s\n' 'approval error: trailer parsing failed' >&2
    exit 2
  }
  result=$(printf '%s\n' "$trailers" | awk -f "$script_dir/approval.awk") || {
    printf '%s\n' 'approval error: trailer validation failed' >&2
    exit 2
  }
  case $result in
    PASS:*)
      printf '%s\n' "$result"
      exit 0
      ;;
    FAIL:*)
      printf '%s\n' "$result"
      exit 1
      ;;
  esac
done << EOF
$commits
EOF
printf 'FAIL: no matching %s approval trailer for %s\n' "$kind" "$relative"
exit 1
