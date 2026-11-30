#!/usr/bin/env bash
# scripts/materialize basics: fresh fill, second run is a no-op, --offline
# makes no git/network calls, --offline fails when the store is missing.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
mat="$here/../scripts/materialize"
. "$here/_fixture.sh"

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
src="$tmp/src"; root="$tmp/root"; mkdir -p "$root"
head="$(fixture_src "$src")"
fixture_manifest "$root" "file://$src"

# 1) fresh fill: every manifest entry lands in the store at the pinned commit.
"$mat" --root "$root" >/dev/null || { echo "first materialize failed"; exit 1; }
[ -f "$root/.scad-libs/fans/fans.scad" ] || { echo "fans not materialized"; exit 1; }
[ -f "$root/.scad-libs/honeycomb/honeycomb.scad" ] || { echo "honeycomb not materialized"; exit 1; }
cmp -s "$root/.scad-libs/fans/fans.scad" "$src/libraries/fans/fans.scad" \
  || { echo "fans content mismatch"; exit 1; }
grep -q "commit = \"$head\"" "$root/scad.lock" || { echo "lock missing pinned commit $head"; exit 1; }
entries="$(ls -A "$root/.scad-libs" | sort | tr '\n' ' ')"
[ "$entries" = "fans honeycomb " ] || { echo "unexpected store contents: $entries"; exit 1; }

# 2) second run changes nothing — file contents and mtimes stay untouched.
before="$(cd "$root" && find .scad-libs scad.lock -type f -printf '%p %s %T@\n' | sort | sha256sum)"
"$mat" --root "$root" >/dev/null || { echo "second run failed"; exit 1; }
after="$(cd "$root" && find .scad-libs scad.lock -type f -printf '%p %s %T@\n' | sort | sha256sum)"
[ "$before" = "$after" ] || { echo "second run was not a no-op"; exit 1; }

# 3) --offline succeeds with git blocked — proves no git/network calls.
block="$tmp/block"; fixture_block_git "$block"
PATH="$block:$PATH" "$mat" --offline --root "$root" >/dev/null \
  || { echo "offline run failed"; exit 1; }

# 4) --offline without a prior online run fails.
rm -rf "$root/.scad-libs"
if PATH="$block:$PATH" "$mat" --offline --root "$root" >/dev/null 2>&1; then
  echo "offline succeeded without a store"; exit 1
fi

echo ok
