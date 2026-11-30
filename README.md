# openscad-projects

Printable OpenSCAD projects — rack chassis, trays, faceplates, enclosures. The
shared libraries these projects import live in a separate repo
([Zaephor/openscad-libs](https://github.com/Zaephor/openscad-libs)); this repo
pins the exact copies it consumes in `scad.toml` / `scad.lock` and materializes
them into `.scad-libs/` (see [docs/DEPENDENCIES.md](docs/DEPENDENCIES.md)).

## Quick start

```bash
scripts/materialize        # fill .scad-libs/ from scad.toml (one-time, needs network)
make help                  # list all targets
make run P=<project>       # open a project in OpenSCAD (OPENSCADPATH preset)
make render P=<project>    # regenerate a project's render
make new-project NAME=foo [MULTIPART=1]
make check                 # lint conventions + compile-check all .scad
make test                  # tooling test suite
make list                  # list projects
```

Libraries are imported namespaced by folder once `OPENSCADPATH` points at
`.scad-libs/` (the `make`/`scripts/openscad.sh` launcher sets this for you):

```scad
use <fans/fans.scad>;
```

## Projects

(projects land as they are ported over — see `make list`.)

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

**Dimensional data is not claimed.** The measured values in library `RESEARCH.md`
files and returned by data accessors (`rack10_u()`, `keystone_pitch()`, and the
rest) are facts about physical objects, not creative expression. Reuse the
numbers for any purpose, commercial included. What the license covers is the
expression around them: prose, organization, provenance analysis, and all
geometry code.

**Third-party sources.** External references are cited for provenance in the
library repo, which is a convention independent of licensing. Where third-party
*code* is ever incorporated, its own license notice is preserved alongside it —
for example
[spuder/10-Inch-Rack-OpenSCAD](https://github.com/spuder/10-Inch-Rack-OpenSCAD)
(MIT, © 2025 Spencer Owen).

See [CONTRIBUTING.md](CONTRIBUTING.md) for conventions.
