#!/usr/bin/env bash
# Prepare two independent worker worktrees from the original checkout.
# --parallel-safe confirms that the coordinator checked the setup and Git hooks.
# Print two tab-separated attempt and child status rows in input order to stdout.
# Print each child's output under its attempt ID to stderr.
set -euo pipefail

if [ "$#" -ne 8 ] || [ "$1" != --parallel-safe ]; then
  printf '%s\n' 'usage: prepare-worktree-pair.sh --parallel-safe BASE ATTEMPT_1 BRANCH_1 PATH_1 ATTEMPT_2 BRANCH_2 PATH_2' >&2
  exit 2
fi
base=$2
first_attempt=$3
first_branch=$4
first_path=$5
second_attempt=$6
second_branch=$7
second_path=$8

if [ -z "${SIFT_ROOT:-}" ] || [ -z "${SIFT_PREPARE_RUN_ID:-}" ]; then
  printf '%s\n' 'prepare-worktree-pair: set SIFT_ROOT and SIFT_PREPARE_RUN_ID' >&2
  exit 2
fi
for attempt in "$first_attempt" "$second_attempt"; do
  case "$attempt" in
    ''|*[[:cntrl:]]*)
      printf '%s\n' 'prepare-worktree-pair: attempt IDs must be nonempty and contain no control characters' >&2
      exit 2
      ;;
  esac
done
# Resolve aliases in the existing prefix without creating the missing directories.
destination() {
  local path=$1 suffix='' parent
  case "$path" in *[[:cntrl:]]*) return 1 ;; /*) ;; *) return 1 ;; esac
  while [ ! -d "$path" ]; do
    [ ! -e "$path" ] && [ ! -L "$path" ] || return 1
    case "${path##*/}" in
      ..) return 1 ;;
      ''|.) ;;
      *) suffix="/${path##*/}$suffix" ;;
    esac
    path=${path%/*}
    [ -n "$path" ] || path=/
  done
  [ -n "$suffix" ] || return 1
  parent=$(cd -P -- "$path" && pwd -P) || return 1
  printf '%s%s\n' "${parent%/}" "$suffix"
}
if ! first_dir=$(destination "$first_path") || ! second_dir=$(destination "$second_path"); then
  echo 'prepare-worktree-pair: supply two fresh absolute worktree paths' >&2
  exit 2
fi
if [ "$first_attempt" = "$second_attempt" ] || [ "$first_branch" = "$second_branch" ] ||
   [[ "$first_dir/" == "$second_dir/"* || "$second_dir/" == "$first_dir/"* ]]; then
  echo 'prepare-worktree-pair: use distinct attempts and branches and disjoint paths' >&2
  exit 2
fi
git check-ref-format --branch "$base" > /dev/null || exit 2
commit=$(git rev-parse --verify "$base^{commit}") || exit 2

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
prepare="$script_dir/prepare-worktree.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/sift-prepare-pair.XXXXXXXXXX") || exit 2
trap 'rm -rf "$scratch"' EXIT

# If the parent alone receives a signal, let both setup hooks finish. A
# trapped signal interrupts Bash wait, so collect the actual child status.
interrupted=0
trap 'interrupted=143; retry_wait=true' TERM
trap 'interrupted=130; retry_wait=true' INT
trap 'interrupted=129; retry_wait=true' HUP
wait_for_setup() {
  local status retry_wait
  while :; do
    retry_wait=false
    if wait "$1"; then return 0; else status=$?; fi
    if [ "$retry_wait" = false ] || [ "$status" -le 128 ]; then return "$status"; fi
  done
}

SIFT_PREPARE_ATTEMPT_ID="$first_attempt" "$prepare" "$commit" "$first_branch" "$first_path" > "$scratch/first" 2>&1 &
first_pid=$!
SIFT_PREPARE_ATTEMPT_ID="$second_attempt" "$prepare" "$commit" "$second_branch" "$second_path" > "$scratch/second" 2>&1 &
second_pid=$!

first_status=0
second_status=0
wait_for_setup "$first_pid" || first_status=$?
wait_for_setup "$second_pid" || second_status=$?

printf '%s\t%d\n' "$first_attempt" "$first_status" "$second_attempt" "$second_status"
{
  printf '[%s]\n' "$first_attempt"
  cat "$scratch/first"
  printf '\n[%s]\n' "$second_attempt"
  cat "$scratch/second"
} >&2

[ "$interrupted" -eq 0 ] || exit "$interrupted"
[ "$first_status" -eq 0 ] && [ "$second_status" -eq 0 ]
