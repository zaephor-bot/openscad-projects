#!/usr/bin/env bash
# A scad.local.toml entry pointing fans at a local folder makes .scad-libs/fans
# hold that folder's contents, with no SHA pin — and scad.lock stays untouched,
# while --locked ignores the override.
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/_materialize_fixture.sh"
cd "$MT_ROOT" || exit 1

mt_manifest
python3 scripts/materialize >/dev/null 2>&1 || { echo "setup materialize failed"; exit 1; }
grep -q "commit = \"$MT_COMMIT\"" scad.lock || { echo "setup: lock missing pinned commit"; exit 1; }
cp scad.lock lock.pinned

# A local checkout with different content.
mkdir "$MT_BASE/local-fans"
printf '// SPDX-License-Identifier: CC-BY-NC-SA-4.0\nmodule fans_local_marker() { cube([2, 2, 2]); }\n' > "$MT_BASE/local-fans/fans.scad"
printf 'local checkout\n' > "$MT_BASE/local-fans/LOCAL.md"
cat > scad.local.toml <<EOF
[fans]
path = "$MT_BASE/local-fans"
EOF

python3 scripts/materialize > run.log 2>&1 || { echo "materialize with override failed"; cat run.log; exit 1; }

test -f .scad-libs/fans/LOCAL.md          || { echo ".scad-libs/fans does not hold the override folder's contents"; exit 1; }
grep -q fans_local_marker .scad-libs/fans/fans.scad || { echo "override content not copied"; exit 1; }
diff -q lock.pinned scad.lock             || { echo "override rewrote scad.lock (must stay pinned)"; exit 1; }
grep -q "local override" run.log          || { echo "override not reported: $(cat run.log)"; exit 1; }

# The other library stays pinned (override applies to that one library only).
test -f .scad-libs/honeycomb/honeycomb.scad || { echo "honeycomb lost"; exit 1; }

# --locked ignores overrides (warns) and restores the pinned content.
out="$(python3 scripts/materialize --locked 2>&1)"; rc=$?
test "$rc" -eq 0                          || { echo "--locked failed with a local override present: $out"; exit 1; }
echo "$out" | grep -q "ignoring scad.local.toml override for 'fans'" || { echo "--locked does not warn about the ignored override: $out"; exit 1; }
grep -q fans_local_marker .scad-libs/fans/fans.scad \
  && { echo "--locked must restore pinned content, not the override"; exit 1; }
diff -q lock.pinned scad.lock             || { echo "--locked rewrote scad.lock"; exit 1; }

echo ok
