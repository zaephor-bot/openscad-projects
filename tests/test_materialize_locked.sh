#!/usr/bin/env bash
# A manifest edit without a lock refresh makes --locked exit non-zero and name
# the stale entry (changed ref, added entry, removed entry).
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/_materialize_fixture.sh"
cd "$MT_ROOT" || exit 1

mt_manifest
python3 scripts/materialize >/dev/null 2>&1 || { echo "setup materialize failed"; exit 1; }
cp scad.lock lock.pristine

# (a) edited ref — lock no longer matches the manifest.
sed -i 's/ref = "main"/ref = "develop"/' scad.toml
out="$(python3 scripts/materialize --locked 2>&1)"; rc=$?
test "$rc" -ne 0 || { echo "--locked accepted an edited ref without lock refresh"; exit 1; }
echo "$out" | grep -q "'fans'" || { echo "stale-ref error does not name the entry: $out"; exit 1; }

# (b) added entry — lock has no record for it.
cp lock.pristine scad.lock
mt_manifest '
[[library]]
name = "drives"
repo = "'"$MT_REPO"'"
ref = "main"
path = "drives"'
out="$(python3 scripts/materialize --locked 2>&1)"; rc=$?
test "$rc" -ne 0 || { echo "--locked accepted an unlocked new entry"; exit 1; }
echo "$out" | grep -q "'drives'" || { echo "missing-entry error does not name it: $out"; exit 1; }

# (c) removed entry — lock still carries it.
cp lock.pristine scad.lock
cat > scad.toml <<EOF
[[library]]
name = "fans"
repo = "$MT_REPO"
ref = "main"
path = "fans"
EOF
out="$(python3 scripts/materialize --locked 2>&1)"; rc=$?
test "$rc" -ne 0 || { echo "--locked accepted a lock entry missing from the manifest"; exit 1; }
echo "$out" | grep -q "'honeycomb'" || { echo "orphan-entry error does not name it: $out"; exit 1; }

# Sanity: with manifest and lock back in sync, --locked passes.
cp lock.pristine scad.lock
mt_manifest
python3 scripts/materialize --locked >/dev/null 2>&1 || { echo "--locked failed on a in-sync manifest+lock"; exit 1; }

echo ok
