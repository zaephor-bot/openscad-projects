#!/usr/bin/env bash
# A duplicate name across manifest entries must exit non-zero and name it.
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/_materialize_fixture.sh"
cd "$MT_ROOT" || exit 1

cat > scad.toml <<EOF
[[library]]
name = "fans"
repo = "$MT_REPO"
ref = "main"
path = "fans"

[[library]]
name = "fans"
repo = "$MT_REPO"
ref = "main"
path = "honeycomb"
EOF

out="$(python3 scripts/materialize 2>&1)"; rc=$?
test "$rc" -ne 0 || { echo "duplicate name accepted"; exit 1; }
echo "$out" | grep -q "'fans'" || { echo "duplicate-name error does not name the entry: $out"; exit 1; }
test ! -e scad.lock || { echo "lock written despite duplicate error"; exit 1; }

echo ok
