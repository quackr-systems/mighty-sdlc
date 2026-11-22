#!/bin/sh

if [ "$#" -lt 2 ]; then
  printf '%s\n' 'usage: validate.sh <type> <path> [--allow-folder-override] [--allow-filename-override]' >&2
  exit 2
fi

SDLC_KIND=$1
case $2 in /*) SDLC_PATH=$2 ;; *) SDLC_PATH=$PWD/$2 ;; esac
SDLC_ALLOW_FOLDER=0
SDLC_ALLOW_FILENAME=0
shift 2
for option; do
  case $option in
    --allow-folder-override) SDLC_ALLOW_FOLDER=1 ;;
    --allow-filename-override) SDLC_ALLOW_FILENAME=1 ;;
    *)
      printf 'validator error: unknown option: %s\n' "$option" >&2
      exit 2
      ;;
  esac
done

script_dir=$(CDPATH='' cd -P "$(dirname "$0")" && pwd -P) || exit 2
contract=$script_dir/../references/contract.psv
program=$script_dir/validate.awk
if [ ! -s "$contract" ] || [ ! -r "$program" ] || [ ! -r "$SDLC_PATH" ] || ! command -v awk > /dev/null 2>&1; then
  printf '%s\n' 'validator error: artifact, contract, awk program, or awk is unavailable' >&2
  exit 2
fi
parent=${SDLC_PATH%/*}
name=${SDLC_PATH##*/}
parent=$(CDPATH='' cd -P "$parent" && pwd -P) || exit 2
SDLC_PATH=$parent/$name
export SDLC_KIND SDLC_PATH SDLC_ALLOW_FOLDER SDLC_ALLOW_FILENAME
LC_ALL=C
export LC_ALL
awk -F '[|]' -f "$program" "$contract" "$SDLC_PATH"
