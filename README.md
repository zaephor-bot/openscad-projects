# openscad-projects

Printable OpenSCAD projects — parametric parts, enclosures, and mounts built
on the shared [openscad-libs](https://github.com/Zaephor/openscad-libs)
libraries, which this repo consumes as pinned dependencies.

## Quick start

```bash
make deps                  # materialize pinned libraries into .scad-libs/
make help                  # list all targets
make run P=<project>       # open a project in OpenSCAD (OPENSCADPATH preset)
make render P=<project>    # regenerate a project's render
make new-project NAME=foo [MULTIPART=1]
make check                 # lint conventions + compile-check all .scad
make test                  # tooling test suite
make list                  # list projects
```

Libraries are imported namespaced by folder once `OPENSCADPATH` points at
`.scad-libs/` (the `make`/`scripts/openscad.sh` launcher sets this for you;
`make deps` fills it):

```scad
use <fans/fans.scad>;
```

See [docs/DEPENDENCIES.md](docs/DEPENDENCIES.md) for `scad.toml` /
`scad.lock`, the `--locked`/`--offline` modes, and local-override flow.

## Projects

No projects yet — the bootstrap lives in the tooling; port tickets add the
projects from [openscad-libs](https://github.com/Zaephor/openscad-libs).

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

**Dimensional data is not claimed.** The measured values returned by the
libraries' data accessors (`rack10_u()`, `keystone_pitch()`, and the rest) are
facts about physical objects, not creative expression. Reuse the numbers for
any purpose, commercial included. What the license covers is the expression
around them: prose, organization, provenance analysis, and all geometry code.

See [CONTRIBUTING.md](CONTRIBUTING.md) for conventions.
