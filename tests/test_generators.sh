#!/usr/bin/env bash
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

cleanup() { rm -rf projects/_tsingle projects/_tmulti projects/_t-proj; }
cleanup

bash scripts/new-project.sh _tsingle || { echo "new-project failed"; cleanup; exit 1; }
test -f projects/_tsingle/_tsingle.scad || { echo "project scad not renamed"; cleanup; exit 1; }
if grep -qr '__NAME__' projects/_tsingle; then echo "placeholder left in project"; cleanup; exit 1; fi
head -n 1 projects/_tsingle/_tsingle.scad | grep -qx '// SPDX-License-Identifier: CC-BY-NC-SA-4.0' \
  || { echo "scaffold missing SPDX line 1"; cleanup; exit 1; }

bash scripts/new-project.sh _tmulti --multipart || { echo "multipart failed"; cleanup; exit 1; }
test -f projects/_tmulti/assembly.scad || { echo "no assembly.scad"; cleanup; exit 1; }
test -f projects/_tmulti/parts/body.scad || { echo "no parts/body.scad"; cleanup; exit 1; }
grep -q 'explode = 0; // \[0:0.01:1\]' projects/_tmulti/assembly.scad || { echo "no explode slider"; cleanup; exit 1; }
grep -q 'show_body = true;' projects/_tmulti/assembly.scad || { echo "no part bool"; cleanup; exit 1; }
if grep -qr '__NAME__' projects/_tmulti; then echo "placeholder left in project"; cleanup; exit 1; fi

# Refuses to overwrite.
if bash scripts/new-project.sh _tsingle 2>/dev/null; then echo "did not refuse existing"; cleanup; exit 1; fi

# --- Hyphenated name: identifiers must be underscored, paths stay hyphenated. ---
# Compiles with the real renderer against the materialized libraries.
command -v openscad >/dev/null 2>&1 || { echo "openscad not on PATH"; cleanup; exit 1; }
if [ ! -d "$root/.scad-libs" ]; then
  python3 "$root/scripts/materialize" --locked >/dev/null || { echo "materialize --locked failed"; cleanup; exit 1; }
fi

osc() { "$root/scripts/openscad.sh" --export-format stl -o /dev/null "$1" 2>&1; }

bash scripts/new-project.sh _t-proj || { echo "hyphen new-project failed"; cleanup; exit 1; }
test -f projects/_t-proj/_t-proj.scad || { echo "hyphen project scad not renamed"; cleanup; exit 1; }
grep -q 'module _t_proj' projects/_t-proj/_t-proj.scad || { echo "project ident not underscored"; cleanup; exit 1; }
if grep -qrE '__NAME__|__IDENT__' projects/_t-proj; then echo "placeholder token left in project"; cleanup; exit 1; fi
out="$(osc projects/_t-proj/_t-proj.scad)"
if echo "$out" | grep -qiE 'ERROR:|Assertion .* failed'; then echo "hyphen project fails to parse:"; echo "$out"; cleanup; exit 1; fi

cleanup
echo ok
