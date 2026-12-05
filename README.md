# openscad-projects

Printable 3D-print **projects** (OpenSCAD), split out of
[Zaephor/openscad-libs](https://github.com/Zaephor/openscad-libs). The shared
libraries these projects import stay upstream; this repo pins them by commit
via `scad.toml` + `scad.lock` and materializes them into a local
`.scad-libs/` folder with `scripts/materialize` (see
[docs/DEPENDENCIES.md](docs/DEPENDENCIES.md)).

## Quick start

```bash
python3 scripts/materialize   # or: make deps — fill .scad-libs/ from scad.lock
make help                     # list all targets
make run P=<project>          # open a project in OpenSCAD (OPENSCADPATH preset)
make render P=<project>       # regenerate a project's render
make new-project NAME=bar [MULTIPART=1]
make check                    # lint conventions + compile-check all .scad
make test                     # tooling test suite
make list                     # list projects
```

Libraries are imported namespaced by folder once `OPENSCADPATH` points at
`.scad-libs/` (`scripts/openscad.sh` and the make targets set this for you):

```scad
use <fans/fans.scad>;
```

Pinned libraries (11): connectors, drives, fans, heatset, honeycomb, keystone,
motherboards, pcie-bracket, rack-support, rack10, sbc.

## Projects

_(none yet — scaffold with `make new-project NAME=<name> [MULTIPART=1]`.)_

## License

Copyright (c) 2026 Zaephor.

Licensed under [Creative Commons Attribution-NonCommercial-ShareAlike 4.0
International](LICENSE) (`CC-BY-NC-SA-4.0`). You may use, modify, print, and
share this work for **non-commercial** purposes, with attribution, and any
derivative you share must carry the same license.

**Commercial use** — selling prints, bundling this work into a product, or any
other revenue-generating use — is **not** granted by the public license. It is
available separately: [open an
issue](https://github.com/Zaephor/openscad-projects/issues) to discuss terms.

**Dimensional data is not claimed.** The measured values in the upstream
libraries' `RESEARCH.md` files and returned by their data accessors
(`rack10_u()`, `keystone_pitch()`, and the rest) are facts about physical
objects, not creative expression. Reuse the numbers for any purpose,
commercial included. What the license covers is the expression around them:
prose, organization, provenance analysis, and all geometry code.

**Third-party sources.** External references are cited upstream for
provenance, which is a repo convention independent of licensing. Where
third-party *code* is ever incorporated, its own license notice is preserved
alongside it.

See [CONTRIBUTING.md](CONTRIBUTING.md) for conventions and
[docs/DEPENDENCIES.md](docs/DEPENDENCIES.md) for the dependency workflow.
