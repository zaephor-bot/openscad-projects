#!/usr/bin/env bash
# Acceptance: a manifest edit without a lock refresh makes --locked exit
# non-zero and name the stale entry.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"

# Fixture copy of the repo's dependency files; ROOT is derived from the script
# location, so a copied scripts/materialize works against the tmp tree.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/scripts"
cp "$root/scripts/materialize" "$tmp/scripts/"
cp "$root/scad.toml" "$root/scad.lock" "$tmp/"
chmod +x "$tmp/scripts/materialize"

# Share the repo's git cache so the fixture needs no fresh clone; prime it if
# a standalone run has not materialized yet.
if [ ! -d "$root/.scad-depot" ]; then
  (cd "$root" && python3 -I scripts/materialize --locked >/dev/null)
fi
export SCAD_DEPOT_DIR="$root/.scad-depot"

# Baseline: the unmodified pair is consistent under --locked.
python3 -I "$tmp/scripts/materialize" --locked >/dev/null

# A manifest entry added without a lock refresh must fail, naming the entry.
cat >> "$tmp/scad.toml" <<'EOF'

[[library]]
name = "ghost"
path = "libraries/fans"
EOF
if out="$(python3 -I "$tmp/scripts/materialize" --locked 2>&1)"; then
  echo "--locked accepted an unrefreshed manifest addition"; exit 1
fi
echo "$out" | grep -q 'ghost' || { echo "stale entry 'ghost' not named:"; echo "$out"; exit 1; }

# Restore, then change an existing entry's identity (path) — same rule.
cp "$root/scad.toml" "$tmp/scad.toml"
sed -i 's#path = "libraries/honeycomb"#path = "libraries/honeycomb-renamed"#' "$tmp/scad.toml"
if out="$(python3 -I "$tmp/scripts/materialize" --locked 2>&1)"; then
  echo "--locked accepted an unrefreshed manifest edit"; exit 1
fi
echo "$out" | grep -q 'honeycomb' || { echo "stale entry 'honeycomb' not named:"; echo "$out"; exit 1; }
echo ok
