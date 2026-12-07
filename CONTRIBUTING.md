# Contributing

## Dependencies (shared libraries)

Libraries live in the upstream [Zaephor/openscad-libs](https://github.com/Zaephor/openscad-libs)
monorepo; this repo consumes them as pinned dependencies. `scad.toml` lists
them, `scad.lock` pins the resolved commits, and `scripts/materialize` copies
them into the gitignored `.scad-libs/` store that `scripts/openscad.sh` points
`OPENSCADPATH` at. Field-by-field formats, commands, and the local-override
flow are documented in [docs/DEPENDENCIES.md](docs/DEPENDENCIES.md).

- After cloning: `make deps` (CI: `scripts/materialize --locked`).
- Changed `scad.toml`? Run `scripts/materialize` and commit the refreshed `scad.lock` in the same change.
- Never edit `scad.lock` by hand; never edit anything under `.scad-libs/` — it is generated.

## Projects (`projects/<name>/`)
- Required: `README.md` (embeds >=1 image from `renders/`), `PRINTING.md`.
- Single-part: entry `<name>.scad`. Multipart: entry `assembly.scad` + `parts/`.
- Multipart `assembly.scad` MUST expose `explode = 0; // [0:0.01:1]` and one
  `show_<part> = true;` per part; each part offsets along its own vector scaled
  by `explode` (0 = assembled, 1 = exploded).
- Create with `make new-project NAME=<name> [MULTIPART=1]`.

## Before pushing
- `make deps` — materialize libraries (fresh clones only).
- `make check` — conventions + compile must pass.
- Every `.scad` under `projects/` must open with
  `// SPDX-License-Identifier: CC-BY-NC-SA-4.0` on line 1; `make check`
  enforces this and the scaffolding templates already emit it.
- `make render P=<project>` — refresh renders (CI also regenerates on `main`).
- `make test` — tooling test suite.
- If you add or remove a project — or materially change a library's public API
  upstream — update the top-level `README.md` Projects list in the same change.
  (The top README is the repo's index; keep it in sync so it doesn't drift.)

### Rendering locally without a GPU (dind)

`make render` uses OpenSCAD's GL preview and needs an X/GL stack; it segfaults in
GL-less sandboxes. To render there, use the dind sidecar:

    make render-dind P=<project>     # one project
    make render-dind-all             # every project

This runs the same pipeline inside a Docker container (OpenSCAD 2021.01 + xvfb +
software GL), matching CI output. CI (`render.yml`) renders natively with its own
xvfb and does not use this path. Run `make deps` first so `.scad-libs/` exists
to ship into the container.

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
