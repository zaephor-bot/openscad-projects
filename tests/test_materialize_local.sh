#!/usr/bin/env bash
# scad.local.toml override: an entry pointed at a local checkout lands that
# folder's contents in .scad-libs/ with no SHA pin applied; other entries stay
# pinned; the lock keeps the recorded pin; --offline works with overrides.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
mat="$here/../scripts/materialize"
. "$here/_fixture.sh"

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
src="$tmp/src"; root="$tmp/root"; mkdir -p "$root"
fixture_src "$src" >/dev/null
fixture_manifest "$root" "file://$src"
"$mat" --root "$root" >/dev/null || { echo "setup materialize failed"; exit 1; }
lock_pinned="$(sha256sum "$root/scad.lock" | cut -d' ' -f1)"

# local checkout with clearly different content
myfans="$tmp/my-fans"
mkdir -p "$myfans"
cat > "$myfans/my.scad" <<'EOS'
// SPDX-License-Identifier: CC-BY-NC-SA-4.0
module local_only() { sphere(3); }
EOS

cat > "$root/scad.local.toml" <<EOF
[[library]]
name = "fans"
path = "$myfans"
EOF

out="$("$mat" --root "$root" 2>&1)" || { echo "override run failed: $out"; exit 1; }

# .scad-libs/fans holds exactly that folder's contents — not the pinned copy.
cmp -s "$root/.scad-libs/fans/my.scad" "$myfans/my.scad" \
  || { echo "override content missing from store"; exit 1; }
[ -f "$root/.scad-libs/fans/fans.scad" ] \
  && { echo "store still holds pinned fans content"; exit 1; }

# no SHA pin: the local copy is not validated against (nor does it rewrite) the
# recorded pin — honeycomb stays locked, fans keeps its upstream pin untouched.
grep -q 'name = "honeycomb"' "$root/scad.lock" || { echo "lock lost honeycomb"; exit 1; }
grep -q 'name = "fans"' "$root/scad.lock" || { echo "lock lost the fans pin"; exit 1; }
[ "$(sha256sum "$root/scad.lock" | cut -d' ' -f1)" = "$lock_pinned" ] \
  || { echo "override rewrote scad.lock"; exit 1; }

# the next run keeps mirroring the local folder (idempotent override)
touch "$myfans/extra.scad"
"$mat" --root "$root" >/dev/null || { echo "second override run failed"; exit 1; }
[ -f "$root/.scad-libs/fans/extra.scad" ] || { echo "override not re-mirrored"; exit 1; }
rm "$myfans/extra.scad"
"$mat" --root "$root" >/dev/null || { echo "third override run failed"; exit 1; }
[ -f "$root/.scad-libs/fans/extra.scad" ] \
  && { echo "override did not remove stale file"; exit 1; }

# --locked with an active override skips the overridden entry (no false stale)
"$mat" --locked --root "$root" >/dev/null || { echo "--locked + override failed"; exit 1; }

# --offline still materializes overrides (local copy needs no network)
block="$tmp/block"; fixture_block_git "$block"
rm -rf "$root/.scad-libs/fans"   # only the overridden entry; honeycomb stays
PATH="$block:$PATH" "$mat" --offline --root "$root" >/dev/null \
  || { echo "offline + override failed"; exit 1; }
cmp -s "$root/.scad-libs/fans/my.scad" "$myfans/my.scad" \
  || { echo "offline override content missing"; exit 1; }

# override naming an unknown library fails
cat > "$root/scad.local.toml" <<EOF
[[library]]
name = "nope"
path = "$myfans"
EOF
"$mat" --root "$root" >/dev/null 2>&1 \
  && { echo "unknown override name did not fail"; exit 1; }

# removing the override returns fans to the pinned commit
rm "$root/scad.local.toml"
"$mat" --root "$root" >/dev/null || { echo "post-override run failed"; exit 1; }
[ -f "$root/.scad-libs/fans/fans.scad" ] || { echo "pinned fans not restored"; exit 1; }
[ -f "$root/.scad-libs/fans/my.scad" ] && { echo "local copy not replaced by pin"; exit 1; }

echo ok
