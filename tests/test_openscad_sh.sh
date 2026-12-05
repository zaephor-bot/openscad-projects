#!/usr/bin/env bash
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
sh="$root/scripts/openscad.sh"

# Stub openscad so we test our wrapper, not the renderer.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/openscad" <<'EOF'
#!/usr/bin/env bash
echo "OPENSCADPATH=$OPENSCADPATH"
echo "ARGS=$*"
EOF
chmod +x "$tmp/openscad"

# The wrapper refuses to run without a materialized .scad-libs/.
mkdir -p "$root/.scad-libs"

out="$(PATH="$tmp:$PATH" "$sh" --version 2>/dev/null)"

echo "$out" | grep -q "OPENSCADPATH=$root/.scad-libs" || { echo "bad OPENSCADPATH: $out"; exit 1; }
echo "$out" | grep -q "ARGS=--version" || { echo "args not forwarded: $out"; exit 1; }

# Missing .scad-libs must be a clear failure, not a silent OpenSCAD run.
mv "$root/.scad-libs" "$tmp/libs.parked"
if PATH="$tmp:$PATH" "$sh" --version >/dev/null 2>&1; then
  mv "$tmp/libs.parked" "$root/.scad-libs"
  echo "wrapper ran without .scad-libs"; exit 1
fi
mv "$tmp/libs.parked" "$root/.scad-libs"
echo ok
