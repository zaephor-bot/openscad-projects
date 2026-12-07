#!/usr/bin/env bash
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

cleanup() { rm -rf projects/_tsingle projects/_tmulti projects/_t-proj; }
cleanup

bash scripts/new-project.sh _tsingle || { echo "new-project failed"; cleanup; exit 1; }
test -f projects/_tsingle/_tsingle.scad || { echo "project scad not renamed"; cleanup; exit 1; }
grep -q '__NAME__' -r projects/_tsingle && { echo "placeholder left in project"; cleanup; exit 1; }

bash scripts/new-project.sh _tmulti --multipart || { echo "multipart failed"; cleanup; exit 1; }
test -f projects/_tmulti/assembly.scad || { echo "no assembly.scad"; cleanup; exit 1; }
test -f projects/_tmulti/parts/body.scad || { echo "no parts/body.scad"; cleanup; exit 1; }
grep -q '__NAME__' -r projects/_tmulti && { echo "placeholder left in project"; cleanup; exit 1; }

# Refuses to overwrite.
if bash scripts/new-project.sh _tsingle 2>/dev/null; then echo "did not refuse existing"; cleanup; exit 1; fi

# --- Hyphenated name: identifiers must be underscored, paths/filenames stay hyphenated. ---
osc() { "$root/scripts/openscad.sh" --export-format stl -o /dev/null "$1" 2>&1; }

bash scripts/new-project.sh _t-proj || { echo "hyphen new-project failed"; cleanup; exit 1; }
test -f projects/_t-proj/_t-proj.scad || { echo "hyphen project scad not renamed"; cleanup; exit 1; }
grep -q 'module _t_proj' projects/_t-proj/_t-proj.scad || { echo "project ident not underscored"; cleanup; exit 1; }
grep -qrE '__NAME__|__IDENT__' projects/_t-proj && { echo "placeholder token left in project"; cleanup; exit 1; }
# It must actually parse/render in OpenSCAD (the real bug):
out="$(osc projects/_t-proj/_t-proj.scad)"
echo "$out" | grep -qiE 'ERROR:|Assertion .* failed' && { echo "hyphen project fails to parse:"; echo "$out"; cleanup; exit 1; }

cleanup
echo ok
