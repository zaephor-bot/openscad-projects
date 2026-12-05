# Contributing

## Projects (`projects/<name>/`)
- Required: `README.md` (embeds >=1 image from `renders/`), `PRINTING.md`.
- Single-part: entry `<name>.scad`. Multipart: entry `assembly.scad` + `parts/`.
- Multipart `assembly.scad` MUST expose `explode = 0; // [0:0.01:1]` and one
  `show_<part> = true;` per part; each part offsets along its own vector scaled
  by `explode` (0 = assembled, 1 = exploded).
- Import shared libraries namespaced by folder — `use <fans/fans.scad>;` —
  with `OPENSCADPATH` pointing at `.scad-libs/` (`scripts/openscad.sh` and the
  make targets set this for you). Library code itself lives in
  [Zaephor/openscad-libs](https://github.com/Zaephor/openscad-libs) and is
  pinned via `scad.toml` + `scad.lock` (see [docs/DEPENDENCIES.md](docs/DEPENDENCIES.md)).
- Create with `make new-project NAME=<name> [MULTIPART=1]`.

## Before pushing
- `make check` — conventions + compile must pass.
- Every `.scad` under `projects/` and `templates/` must open with
  `// SPDX-License-Identifier: CC-BY-NC-SA-4.0` on line 1. `make check`
  enforces this; the scaffolding templates already emit it.
- If you changed `scad.toml` (added/removed/re-pointed a library), run
  `python3 scripts/materialize` and commit the refreshed `scad.lock` in the
  same change. CI runs `scripts/materialize --locked` and fails on drift.
- `make render P=<project>` — refresh renders (CI also regenerates on `main`).
- `make test` — tooling test suite.

## Dependency workflow
- `python3 scripts/materialize` — resolve refs, refresh `scad.lock`, fill
  `.scad-libs/` (or `make deps`).
- `python3 scripts/materialize --locked` — CI mode: materialize exactly what
  `scad.lock` pins; fails naming any stale entry. Same as `make deps LOCKED=1`.
- `python3 scripts/materialize --offline` — after a first online run, works
  with the network blocked.
- `scad.local.toml` (gitignored) points one library at a local checkout while
  developing it — see [docs/DEPENDENCIES.md](docs/DEPENDENCIES.md).

### Rendering locally without a GPU (dind)

`make render` uses OpenSCAD's GL preview and needs an X/GL stack; it segfaults in
GL-less sandboxes. To render there, use the dind sidecar:

    make render-dind P=<project>     # one project
    make render-dind-all             # every project

This runs the same pipeline inside a Docker container (OpenSCAD 2021.01 + xvfb +
software GL), matching CI output. CI (`render.yml`) renders natively with its own
xvfb and does not use this path.

## License and contributions

This repository is licensed under [CC BY-NC-SA
4.0](LICENSE); commercial use is retained by the author and available by
arrangement (see the top-level [README](README.md#license)).

By submitting a contribution — pull request, patch, or otherwise — you grant the
repository owner a perpetual, worldwide, irrevocable, royalty-free right to use,
modify, and relicense that contribution, **including under commercial terms**.
You keep your own copyright and may use your contribution however you like. This
grant exists so the commercial tier stays viable without having to track down
every past contributor.
