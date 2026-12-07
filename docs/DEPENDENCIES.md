# Dependencies

This repo consumes the shared OpenSCAD libraries from
[Zaephor/openscad-libs](https://github.com/Zaephor/openscad-libs) as pinned
dependencies. Three files and one generated folder make that work:

| File | Committed | Purpose |
|---|---|---|
| `scad.toml` | yes | the manifest — which libraries, from where, at which ref |
| `scad.lock` | yes | the pin — the resolved commit and content hash per library |
| `scad.local.toml` | no (gitignored) | local dev overrides — point one library at a checkout |
| `.scad-libs/` | no (gitignored) | the materialized store — a plain copy of each library |

`scripts/materialize` reads the manifest and lock, copies each library's
subtree into `.scad-libs/<name>/`, and (unless `--locked`) refreshes the lock.
`scripts/openscad.sh` sets `OPENSCADPATH` to `.scad-libs/`, so every project's
`use <fans/fans.scad>` line resolves exactly as it did inside the upstream
monorepo. The script is plain Python 3.11+ standard library plus `git`; there
is nothing to install.

## Commands

```bash
make deps                          # scripts/materialize — resolve refs, refresh scad.lock
scripts/materialize --locked       # CI mode — verify against scad.lock, never rewrite it
scripts/materialize --offline      # no network — resolve from the local git cache
```

- After a fresh clone, run `make deps` once (online). It clones each source
  repo into the gitignored `.scad-cache/` and fills `.scad-libs/`.
- `--offline` works after that first run: refs resolve from the cached clone's
  remote-tracking refs, no network is touched.
- `--locked` uses only the commits recorded in `scad.lock` and verifies every
  materialized tree against the recorded content hash. It exits non-zero
  naming the entry whenever the manifest has drifted from the lock (edited
  `repo`/`ref`/`path`, added or removed a library) or a hash does not match.
  It never rewrites `scad.lock`.
- Reworking a library locally? See *Local overrides* below.

## `scad.toml` — the manifest

An array of `[[library]]` tables, one per shared library:

```toml
[[library]]
name = "fans"
repo = "https://github.com/Zaephor/openscad-libs.git"
ref  = "main"
path = "fans"
```

| Field | Meaning |
|---|---|
| `name` | Store folder name and import prefix — `use <name/…>`. Must match `^[A-Za-z0-9._-]+$`; duplicates are an error. |
| `repo` | Git URL (or local path) of the repository containing the library. |
| `ref` | Branch, tag, or full 40-hex commit to resolve. Branch refs are resolved at materialize time and pinned into `scad.lock`. |
| `path` | Repo-relative directory inside `repo` holding the library (copied verbatim). Must not be absolute or contain `..`. |

The `repo`/`ref`/`path` triple is an entry's *identity*. Any change to it
invalidates the lock entry (see `--locked` above).

## `scad.lock` — the pin

Generated file — never edit by hand. One `[[library]]` table per manifest
entry, in manifest order:

```toml
[[library]]
name   = "fans"
repo   = "https://github.com/Zaephor/openscad-libs.git"
ref    = "main"
path   = "fans"
commit = "e07fad1a1f989c5441a3a2ae4a9a90c47c7761db"
hash   = "sha256:…"
```

| Field | Meaning |
|---|---|
| `name`, `repo`, `ref`, `path` | Verbatim copy of the manifest identity the entry was resolved from — this is what `--locked` compares to detect drift. |
| `commit` | Full 40-hex SHA the `ref` resolved to. `--locked` materializes exactly this commit regardless of where the branch has moved. |
| `hash` | Content hash of the materialized tree: `sha256:` followed by the digest computed over every file in sorted relative-path order — for each file, the POSIX relative path, a NUL byte, and the file's own SHA-256 digest. |

Reproducibility rule: **every change to `scad.toml` is committed together with
a regenerated `scad.lock`** (run `scripts/materialize` with no flags).

## CI (`--locked`)

`validate.yml` runs `scripts/materialize --locked` before `make check` and
`make test`; `render.yml` runs it before `make render-all`. A pull request
whose manifest and lock disagree fails there — with a message naming the stale
entry — because `--locked` refuses to guess: it resolves only commits the lock
already pins, so CI builds exactly what the committed pins describe, even if
the upstream branch has moved.

## Local overrides (`scad.local.toml`)

During development you often need an uncommitted library change (a new
accessor a project wants to consume). Create `scad.local.toml` in the repo
root — it is gitignored and never committed:

```toml
[fans]
path = "/home/me/openscad-libs/fans"
```

Run `scripts/materialize` (no flags). The named library is copied from your
checkout instead of the pinned commit — no SHA pin, and `scad.lock` is left
untouched, so the override never leaks into CI or other clones. It applies to
that one library only; everything else stays pinned. Delete the file (or run
`scripts/materialize --locked`, which ignores overrides with a warning) to go
back to the pinned content.
