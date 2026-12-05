#!/usr/bin/env bash
# Acceptance: a duplicate `name` across manifest entries exits non-zero.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/scripts"
cp "$root/scripts/materialize" "$tmp/scripts/"
chmod +x "$tmp/scripts/materialize"

cat > "$tmp/scad.toml" <<'EOF'
repo = "https://example.invalid/libs.git"
ref = "main"

[[library]]
name = "fans"
path = "libraries/fans"

[[library]]
name = "fans"
path = "libraries/other"
EOF

if out="$(python3 -I "$tmp/scripts/materialize" 2>&1)"; then
  echo "duplicate name accepted"; exit 1
fi
echo "$out" | grep -q -i 'duplicate' || { echo "duplicate not reported:"; echo "$out"; exit 1; }
echo ok
