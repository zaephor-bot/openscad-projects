#!/usr/bin/env bash
# Shared fixture helpers for the scripts/materialize bash tests. Source this,
# never execute it. The fixture is a throwaway local git repo holding two tiny
# libraries, cloned via file:// — fully hermetic, no network.

# fixture_src <dir>: create the source repo; echoes its HEAD commit.
fixture_src() {
  local fx="$1"
  git init -q -b main "$fx"
  mkdir -p "$fx/libraries/fans" "$fx/libraries/honeycomb"
  cat > "$fx/libraries/fans/fans.scad" <<'EOS'
// SPDX-License-Identifier: CC-BY-NC-SA-4.0
// fans fixture — tiny stand-in for the real library.
function fan_side(size) = size;
EOS
  cat > "$fx/libraries/fans/README.md" <<'EOS'
# fans
fixture readme
EOS
  cat > "$fx/libraries/honeycomb/honeycomb.scad" <<'EOS'
// SPDX-License-Identifier: CC-BY-NC-SA-4.0
// honeycomb fixture.
module honeycomb_plate() { cube([10, 10, 2]); }
EOS
  git -C "$fx" add -A
  git -C "$fx" -c user.name=fixture -c user.email=fixture@example.com commit -qm "fixture libs"
  git -C "$fx" rev-parse HEAD
}

# fixture_manifest <root> <source-url>: write the two-entry manifest.
fixture_manifest() {
  cat > "$1/scad.toml" <<EOF
[[library]]
name = "fans"
source = "$2"
path = "libraries/fans"
ref = "main"

[[library]]
name = "honeycomb"
source = "$2"
path = "libraries/honeycomb"
ref = "main"
EOF
}

# fixture_block_git <dir>: prepend to PATH to make any `git` call fail — proves
# materialize makes no git/network calls when it should not.
fixture_block_git() {
  mkdir -p "$1"
  printf '#!/usr/bin/env bash\necho "git: blocked by test" >&2\nexit 128\n' > "$1/git"
  chmod +x "$1/git"
}
