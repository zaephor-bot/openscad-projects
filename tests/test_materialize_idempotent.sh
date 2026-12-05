#!/usr/bin/env bash
# Acceptance: running scripts/materialize a second time changes nothing.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

python3 -I scripts/materialize >/dev/null
before_tree="$(find .scad-libs -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum)"
before_lock="$(sha256sum scad.lock)"

python3 -I scripts/materialize >/dev/null
after_tree="$(find .scad-libs -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum)"
after_lock="$(sha256sum scad.lock)"

[ "$before_tree" = "$after_tree" ] || { echo "second run changed .scad-libs"; exit 1; }
[ "$before_lock" = "$after_lock" ] || { echo "second run changed scad.lock"; exit 1; }
echo ok
