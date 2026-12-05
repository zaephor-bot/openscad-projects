#!/usr/bin/env bash
# Launch OpenSCAD with OPENSCADPATH pointed at the materialized .scad-libs/.
# All other scripts go through this so the library path is always correct.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export OPENSCADPATH="$ROOT/.scad-libs"
if [ ! -d "$OPENSCADPATH" ]; then
  echo "openscad.sh: $OPENSCADPATH is missing — run scripts/materialize first." >&2
  exit 1
fi
echo "OPENSCADPATH=$OPENSCADPATH" >&2
exec openscad "$@"
