#!/usr/bin/env bash
# Acceptance: scripts/materialize imports no third-party modules and runs on a
# stock Python 3.11 interpreter with no install step.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

# Standard library only. Anything outside this list is a third-party import.
allowed='argparse hashlib io json os pathlib re shutil subprocess sys tarfile tomllib'

found="$(grep -hE '^[[:space:]]*(import|from)[[:space:]]+' scripts/materialize \
  | sed -E 's#^[[:space:]]*##; s#^from[[:space:]]+([A-Za-z_][A-Za-z0-9_.]*).*#\1#; s#^import[[:space:]]+([A-Za-z_][A-Za-z0-9_.]*).*#\1#' \
  | cut -d. -f1 | sort -u)"
bad="$(comm -23 <(echo "$found" | sort) <(echo $allowed | tr ' ' '\n' | sort))"
if [ -n "$bad" ]; then
  echo "third-party imports found in scripts/materialize:"; echo "$bad"; exit 1
fi

# Runs on a stock interpreter: -I ignores user site-packages entirely.
python3 --version | grep -Eq '3\.(1[1-9]|[2-9][0-9])' || { echo "need Python 3.11+"; exit 1; }
python3 -I scripts/materialize --help >/dev/null
echo ok
