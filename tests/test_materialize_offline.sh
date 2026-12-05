#!/usr/bin/env bash
# Acceptance: after a first run, scripts/materialize --offline succeeds with
# the network blocked (any git subprocess call is a network attempt here).
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

# First run: prime depot + .scad-libs online (no-op if already primed).
python3 -I scripts/materialize --locked >/dev/null

# Block the network: a shim that fails network git subcommands but passes
# local ones (archiving from the local depot cache is allowed offline).
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"
real_git="$(command -v git)"
cat > "$tmp/bin/git" <<SHIM
#!/usr/bin/env bash
case "\$1" in
  clone|fetch|ls-remote|push|pull)
    echo "git \$*" >> "$tmp/git.log"
    echo "network attempt blocked: git \$*" >&2
    exit 97 ;;
  *) exec "$real_git" "\$@" ;;
esac
SHIM
chmod +x "$tmp/bin/git"

# Force a real rebuild: delete the materialized copy, keep the depot cache.
rm -rf .scad-libs

PATH="$tmp/bin:$PATH" python3 -I scripts/materialize --offline >/dev/null

[ -d .scad-libs/fans ] || { echo "offline run did not rebuild .scad-libs"; exit 1; }
if [ -s "$tmp/git.log" ]; then echo "offline run invoked git:"; cat "$tmp/git.log"; exit 1; fi
echo ok
