#!/bin/sh
# Select a backend before running a deterministic review or readability operation.
# stdout belongs to the selected script; selection and fallback messages use stderr.
set -eu

usage() {
  printf '%s\n' 'Usage: run-backend.sh [--r | --python] {review | readability} [arguments...]' >&2
}

preference=auto
case "${1-}" in
  --r) preference=r; shift ;;
  --python) preference=python; shift ;;
  --help|-h) usage; exit 0 ;;
esac

case "${1-}" in
  review|readability) operation=$1; shift ;;
  *) usage; exit 2 ;;
esac

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
r_script="$script_dir/$operation.R"
python_script="$script_dir/$operation.py"

# Run a dependency check only; it does not open the author's document or write outputs.
if [ "$preference" != python ]; then
  if command -v Rscript >/dev/null 2>&1; then
    if r_check=$(Rscript --vanilla "$r_script" --check-deps 2>&1); then
      printf '%s\n' 'Backend: R' >&2
      if [ "$#" -eq 1 ] && [ "$1" = --check-deps ]; then
        printf '%s\n' "$r_check"
        exit 0
      fi
      # Preserve the operation's exit status. Never retry a failed edit with another backend.
      exec Rscript --vanilla "$r_script" "$@"
    fi
    reason="R dependency check failed: $r_check"
  else
    reason='Rscript is unavailable.'
  fi
  if [ "$preference" = r ]; then
    printf '%s\n' "Requested R backend unavailable. $reason" >&2
    exit 69
  fi
  printf '%s\n' "Selecting Python fallback. $reason" >&2
fi

# Python may be installed as python3 or python. Require the documented minimum version.
python_bin=
for candidate in python3 python; do
  if command -v "$candidate" >/dev/null 2>&1 && \
      "$candidate" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' >/dev/null 2>&1; then
    python_bin=$candidate
    break
  fi
done
if [ -z "$python_bin" ]; then
  printf '%s\n' 'Python 3.9+ is unavailable.' >&2
  exit 69
fi
printf '%s\n' 'Backend: Python' >&2
if [ "$#" -eq 1 ] && [ "$1" = --check-deps ]; then
  printf '%s\n' 'Python backend available.'
  exit 0
fi
exec "$python_bin" "$python_script" "$@"
