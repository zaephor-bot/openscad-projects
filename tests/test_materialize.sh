#!/usr/bin/env bash
# Materialize basics against a fixture repo: trees land in .scad-libs/, the
# lock records commits + content hashes, reruns change nothing, --offline
# works with the remote gone, --locked catches a tampered hash.
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/_materialize_fixture.sh"
cd "$MT_ROOT" || exit 1

mt_manifest
python3 scripts/materialize > run1.log 2>&1 || { echo "first materialize failed"; cat run1.log; exit 1; }

test -f .scad-libs/fans/fans.scad                 || { echo "fans not materialized"; exit 1; }
test -f .scad-libs/honeycomb/honeycomb.scad       || { echo "honeycomb not materialized"; exit 1; }
test "$(ls .scad-libs | sort | tr '\n' ' ')" = "fans honeycomb " || { echo ".scad-libs holds unexpected entries: $(ls .scad-libs)"; exit 1; }

grep -q "commit = \"$MT_COMMIT\"" scad.lock       || { echo "lock missing pinned commit"; exit 1; }
n_entries=$(grep -c '^\[\[library\]\]' scad.lock)
test "$n_entries" -eq 2                           || { echo "expected 2 lock entries, got $n_entries"; exit 1; }
grep -Eq '^hash = "sha256:[0-9a-f]{64}"$' scad.lock || { echo "lock missing sha256 content hash"; exit 1; }
grep -q "'fans'" run1.log                         || { echo "materialize output does not name entries"; exit 1; }

# A second run changes nothing: same lock bytes, same library content.
cp scad.lock lock.before
find .scad-libs -type f -exec sha256sum {} + | sort > libs.before
python3 scripts/materialize > run2.log 2>&1 || { echo "second materialize failed"; cat run2.log; exit 1; }
diff -q lock.before scad.lock                     || { echo "second run rewrote scad.lock"; exit 1; }
find .scad-libs -type f -exec sha256sum {} + | sort > libs.after
diff -q libs.before libs.after                    || { echo "second run changed .scad-libs"; exit 1; }

# --offline succeeds with the source repo (the only "network") removed entirely.
mv "$MT_REPO" "$MT_REPO.gone"
python3 scripts/materialize --offline > run3.log 2>&1 \
  || { echo "--offline failed with remote gone"; cat run3.log; exit 1; }
diff -q lock.before scad.lock                     || { echo "--offline rewrote scad.lock"; exit 1; }

# --offline with no cache at all must fail cleanly.
mv .scad-cache cache.gone
if python3 scripts/materialize --offline >/dev/null 2>&1; then
  echo "--offline without a cache should fail"; exit 1
fi
mv cache.gone .scad-cache

# --locked verifies content: a tampered lock hash must fail naming the entry.
mv "$MT_REPO.gone" "$MT_REPO"
bad="sha256:$(printf 'tampered' | sha256sum | cut -d' ' -f1)"
sed -i "s|^hash = \"sha256:[0-9a-f]*\"|hash = \"$bad\"|" scad.lock
out="$(python3 scripts/materialize --locked 2>&1)"; rc=$?
test "$rc" -ne 0                                  || { echo "--locked accepted a tampered hash"; exit 1; }
echo "$out" | grep -q "fans"                      || { echo "--locked hash mismatch does not name the stale entry: $out"; exit 1; }

echo ok
