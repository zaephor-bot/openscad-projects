#!/usr/bin/env bash
# Acceptance: on a fresh clone (no .scad-libs/, no depot cache), a --locked run
# fills .scad-libs/ with exactly the manifest entries at the SHAs recorded in
# scad.lock. Verifies content hashes against the lock independently.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

# Simulate a fresh clone: no materialized libs, no git cache.
rm -rf .scad-libs .scad-depot

python3 -I scripts/materialize --locked >/dev/null

test -d .scad-libs || { echo "no .scad-libs produced"; exit 1; }

python3 - <<'PY'
import hashlib, pathlib, re, sys, tomllib

root = pathlib.Path(".")
manifest = tomllib.loads((root / "scad.toml").read_text())
lock = tomllib.loads((root / "scad.lock").read_text())
if lock.get("lock_version") != 1:
    sys.exit("lock_version mismatch")
entries = lock.get("entry", [])
names = [e["name"] for e in manifest["library"]]
locked_names = [e["name"] for e in entries]
if sorted(names) != sorted(locked_names):
    sys.exit(f"manifest/lock name mismatch: {sorted(names)} vs {sorted(locked_names)}")

def canonical(d):
    h = hashlib.sha256()
    files = sorted(p for p in d.rglob("*") if p.is_file())
    for f in files:
        rel = f.relative_to(d).as_posix()
        h.update(f"{hashlib.sha256(f.read_bytes()).hexdigest()}  {rel}\n".encode())
    return "sha256:" + h.hexdigest()

libs = {p.name for p in (root / ".scad-libs").iterdir()}
if libs != set(names):
    sys.exit(f".scad-libs holds {sorted(libs)}, expected exactly {sorted(names)}")

for e in entries:
    if not re.fullmatch(r"[0-9a-f]{40}", e["commit"]):
        sys.exit(f"{e['name']}: commit is not a 40-hex sha: {e['commit']}")
    got = canonical(root / ".scad-libs" / e["name"])
    if got != e["hash"]:
        sys.exit(f"{e['name']}: hash {got} != lock {e['hash']}")
print(f"verified {len(entries)} entries against scad.lock")
PY
echo ok
