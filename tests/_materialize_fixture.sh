#!/usr/bin/env bash
# Sourced by tests/test_materialize*.sh. Builds a throwaway sandbox:
#   $MT_ROOT    — a repo root holding only scripts/materialize; tests write
#                 their own scad.toml/scad.local.toml here and run the script
#                 in place, so the real repo's files are never touched
#   $MT_REPO    — a local fixture git repo with two tiny libraries (fans,
#                 honeycomb) at $MT_COMMIT
#   mt_teardown — removes both
set -u
MT_BASE="$(mktemp -d)"
MT_ROOT="$MT_BASE/repo"
MT_REPO="$MT_BASE/fixture"
mkdir -p "$MT_ROOT/scripts"
cp "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/scripts/materialize" "$MT_ROOT/scripts/"

git init -q -b main "$MT_REPO"
git -C "$MT_REPO" config user.email test@example.com
git -C "$MT_REPO" config user.name test
mkdir "$MT_REPO/fans" "$MT_REPO/honeycomb"
printf '// SPDX-License-Identifier: CC-BY-NC-SA-4.0\nmodule fans_placeholder() { cube([1, 1, 1]); }\n' > "$MT_REPO/fans/fans.scad"
printf '// SPDX-License-Identifier: CC-BY-NC-SA-4.0\nmodule honeycomb_holes() { cube([1, 1, 1]); }\n' > "$MT_REPO/honeycomb/honeycomb.scad"
git -C "$MT_REPO" add -A
git -C "$MT_REPO" commit -qm 'fixture libraries'
MT_COMMIT="$(git -C "$MT_REPO" rev-parse HEAD)"

mt_teardown() { rm -rf "$MT_BASE"; }
trap mt_teardown EXIT

# mt_manifest [extra-toml-lines...] — write the standard two-library manifest.
mt_manifest() {
  cat > "$MT_ROOT/scad.toml" <<EOF
[[library]]
name = "fans"
repo = "$MT_REPO"
ref = "main"
path = "fans"

[[library]]
name = "honeycomb"
repo = "$MT_REPO"
ref = "main"
path = "honeycomb"
$*
EOF
}
