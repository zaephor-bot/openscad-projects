#!/usr/bin/env bash
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

# Stub openscad so compile-checks succeed without the real renderer.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/openscad" <<'EOF'
#!/usr/bin/env bash
out=""; prev=""
for a in "$@"; do [ "$prev" = "-o" ] && out="$a"; prev="$a"; done
[ -n "$out" ] && : > "$out"
exit 0
EOF
chmod +x "$tmp/openscad"
export PATH="$tmp:$PATH"

# The wrapper gates on a materialized .scad-libs/ even with a stub renderer.
mkdir -p "$root/.scad-libs"

cleanup() { rm -rf projects/_cok projects/_cbad projects/_cmulti; }
cleanup

# A well-formed single-part project must pass.
bash scripts/new-project.sh _cok || { echo "scaffold failed"; cleanup; exit 1; }
: > projects/_cok/renders/_cok.png
bash scripts/check.sh || { echo "valid tree failed check"; cleanup; exit 1; }

# Every .scad under projects/ and templates/ must carry the SPDX header on line 1.
cp projects/_cok/_cok.scad "$tmp/_cok.scad.bak"
tail -n +2 "$tmp/_cok.scad.bak" > projects/_cok/_cok.scad
if bash scripts/check.sh >/dev/null 2>&1; then echo "project missing SPDX header not caught"; cleanup; exit 1; fi
cp "$tmp/_cok.scad.bak" projects/_cok/_cok.scad

# Templates are held to the same bar: scaffolding must emit the header.
cp templates/project-single/__NAME__.scad "$tmp/tpl.scad.bak"
tail -n +2 "$tmp/tpl.scad.bak" > templates/project-single/__NAME__.scad
if bash scripts/check.sh >/dev/null 2>&1; then echo "template missing SPDX header not caught"; cleanup; exit 1; fi
cp "$tmp/tpl.scad.bak" templates/project-single/__NAME__.scad

# The restored tree passes again — proves the two checks above failed for the stated reason.
bash scripts/check.sh || { echo "restored tree failed check"; cleanup; exit 1; }

# A project missing PRINTING.md must fail.
bash scripts/new-project.sh _cbad >/dev/null
: > projects/_cbad/renders/_cbad.png
rm projects/_cbad/PRINTING.md
if bash scripts/check.sh >/dev/null 2>&1; then echo "missing PRINTING.md not caught"; cleanup; exit 1; fi

# A README that does not embed a renders/ image must fail.
bash scripts/new-project.sh _cbad >/dev/null 2>&1 || true
rm -f projects/_cbad/PRINTING.md projects/_cbad/README.md
printf '# _cbad\n\nNo image here.\n' > projects/_cbad/README.md
printf '| Setting | Recommendation |\n|---|---|\n| Material | PLA |\n' > projects/_cbad/PRINTING.md
if bash scripts/check.sh >/dev/null 2>&1; then echo "README without renders embed not caught"; cleanup; exit 1; fi

# A multipart project whose parts/ lack assembly.scad must fail.
bash scripts/new-project.sh _cmulti --multipart >/dev/null
rm projects/_cmulti/assembly.scad
if bash scripts/check.sh >/dev/null 2>&1; then echo "multipart missing assembly.scad not caught"; cleanup; exit 1; fi

cleanup
echo ok
