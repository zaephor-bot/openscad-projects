#!/usr/bin/env bash
# --locked CI mode: an in-sync run passes and refills a missing store; any
# manifest edit without a lock refresh exits non-zero and names the stale
# entry; duplicate manifest names exit non-zero.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
mat="$here/../scripts/materialize"
. "$here/_fixture.sh"

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
src="$tmp/src"; root="$tmp/root"; mkdir -p "$root"
head="$(fixture_src "$src")"
fixture_manifest "$root" "file://$src"

"$mat" --root "$root" >/dev/null || { echo "setup materialize failed"; exit 1; }
lock_before="$(sha256sum "$root/scad.lock" | cut -d' ' -f1)"

# 0) in-sync --locked passes and leaves the lock byte-identical.
"$mat" --locked --root "$root" >/dev/null || { echo "in-sync --locked failed"; exit 1; }
[ "$(sha256sum "$root/scad.lock" | cut -d' ' -f1)" = "$lock_before" ] \
  || { echo "--locked modified scad.lock"; exit 1; }

# 1) a manifest edit without a lock refresh must fail NAMING the entry.
#    1a. new entry missing from the lock:
cat >> "$root/scad.toml" <<EOF

[[library]]
name = "ghost"
source = "file://$src"
path = "libraries/fans"
ref = "main"
EOF
out="$("$mat" --locked --root "$root" 2>&1)"; rc=$?
[ "$rc" -ne 0 ] || { echo "stale new entry did not fail: $out"; exit 1; }
echo "$out" | grep -q "ghost" || { echo "stale error did not name 'ghost': $out"; exit 1; }
[ "$(sha256sum "$root/scad.lock" | cut -d' ' -f1)" = "$lock_before" ] \
  || { echo "failed --locked rewrote scad.lock"; exit 1; }

#    1b. a changed path under an existing name:
fixture_manifest "$root" "file://$src"
sed -i 's#path = "libraries/fans"#path = "libraries/nope"#' "$root/scad.toml"
out="$("$mat" --locked --root "$root" 2>&1)"; rc=$?
[ "$rc" -ne 0 ] || { echo "stale path edit did not fail: $out"; exit 1; }
echo "$out" | grep -q "fans" || { echo "stale error did not name 'fans': $out"; exit 1; }

#    1c. a changed ref under an existing name:
fixture_manifest "$root" "file://$src"
sed -i 's#ref = "main"#ref = "devel"#' "$root/scad.toml"
out="$("$mat" --locked --root "$root" 2>&1)"; rc=$?
[ "$rc" -ne 0 ] || { echo "stale ref edit did not fail: $out"; exit 1; }
echo "$out" | grep -q "fans" || { echo "stale error did not name 'fans': $out"; exit 1; }

# 2) duplicate manifest names must fail (even with a lock present).
fixture_manifest "$root" "file://$src"
cat >> "$root/scad.toml" <<EOF

[[library]]
name = "fans"
source = "file://$src"
path = "libraries/fans"
ref = "main"
EOF
out="$("$mat" --locked --root "$root" 2>&1)"; rc=$?
[ "$rc" -ne 0 ] || { echo "duplicate name did not fail: $out"; exit 1; }
echo "$out" | grep -qi "duplicate" || { echo "duplicate error not reported: $out"; exit 1; }
out="$("$mat" --root "$root" 2>&1)"; rc=$?
[ "$rc" -ne 0 ] || { echo "duplicate name did not fail in plain mode: $out"; exit 1; }

# 3) restored manifest: --locked passes again and refills a deleted store
#    (the fresh-clone CI scenario).
fixture_manifest "$root" "file://$src"
rm -rf "$root/.scad-libs"
"$mat" --locked --root "$root" >/dev/null || { echo "--locked refill failed"; exit 1; }
cmp -s "$root/.scad-libs/fans/fans.scad" "$src/libraries/fans/fans.scad" \
  || { echo "--locked refill content mismatch"; exit 1; }
grep -q "commit = \"$head\"" "$root/scad.lock" || { echo "--locked refill lost the pin"; exit 1; }

echo ok
