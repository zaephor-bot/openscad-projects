# Library dependencies: `scad.toml`, `scad.lock`, and `.scad-libs/`

This repo does not vendor shared OpenSCAD libraries. It pins them: `scad.toml`
declares **what** is consumed, `scad.lock` records **which commit and exact
content** was last resolved, and `scripts/materialize` copies each pinned
library into `.scad-libs/`. The `scripts/openscad.sh` launcher points
`OPENSCADPATH` at `.scad-libs/`, so projects import namespaced exactly as they
would against a checked-out libraries tree:

```scad
use <fans/fans.scad>;
```

No project ever references `libraries/` — only `.scad-libs/` (via the launcher)
and the manifest.

## Commands

| Command | Network | Effect |
|---|---|---|
| `scripts/materialize` | yes | Follow each entry's `ref` (branch head), refresh `scad.lock`, update `.scad-libs/`. The dev workflow. |
| `scripts/materialize --locked` | yes (only when the store is missing/stale) | Honor `scad.lock` pins exactly; exit non-zero naming any entry whose manifest state is not covered by the lock. The CI workflow. |
| `scripts/materialize --offline` | never (no git invoked) | Verify `.scad-libs/` against `scad.lock` only; fails if anything is missing or stale. Use after a first online run. |

`--offline` and `--locked` are mutually exclusive. Both flags and the commands
above are idempotent: when the store already matches the lock, nothing is
rewritten (file contents and mtimes stay untouched).

## `scad.toml` — the manifest

```toml
[[library]]
name = "fans"
source = "https://github.com/Zaephor/openscad-libs.git"
path = "libraries/fans"
ref = "main"
```

One `[[library]]` table per shared library. Fields:

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Store directory name under `.scad-libs/` and the first path component of every `use`/`include` line (`use <fans/fans.scad>;`). Must match `^[A-Za-z0-9._-]+$` and be unique across entries — duplicates make `scripts/materialize` exit non-zero. |
| `source` | yes | Git URL of the repository holding the library. Multiple entries may share one `source`; the repo is cloned once per materialize run. |
| `path` | yes | Directory *inside* the source repo to copy, relative to the repo root (e.g. `libraries/fans`). The **contents** land at `.scad-libs/<name>/`. |
| `ref` | yes | Branch or tag `scripts/materialize` resolves when refreshing the lock (`main` today; a later ticket tightens these to release tags). Ignored by `--locked`, which uses the pinned commit instead. |

## `scad.lock` — the resolution record

```toml
[[library]]
name = "fans"
source = "https://github.com/Zaephor/openscad-libs.git"
path = "libraries/fans"
ref = "main"
commit = "e07fad1a1f989c5441a3a2ae4a9a90c47c7761db"
hash = "sha256-2605f71d3f1b335cd52de08e248475c0364059930cfeccc69aedd922aeac3801"
```

Generated and maintained by `scripts/materialize` — do not edit by hand. One
`[[library]]` table per resolved entry, sorted by `name`. Fields:

| Field | Meaning |
|---|---|
| `name` | The manifest entry this record resolves. |
| `source`, `path`, `ref` | The manifest coordinates the record was resolved from. When the manifest's copy of any of them changes, the record is stale: `--locked` and `--offline` fail naming the entry, and the next plain `scripts/materialize` refreshes it. |
| `commit` | Full SHA of the source-repo commit the library was copied from. `--locked` checks out exactly this commit. |
| `hash` | `sha256-<hex>` over the materialized content: all files under `.scad-libs/<name>/`, walked in sorted relative-path order, each hashed as `<relpath>\0<contents>\n`. Detects any content drift between manifest edits, upstream changes, and the store on disk. |

Entries removed from the manifest drop out of the lock on the next
`scripts/materialize` run. An entry overridden by `scad.local.toml` carries **no
SHA pin**: its lock record is dropped while the override is active (see below).

## `.scad-libs/` — the store

Fully gitignored. Contains one directory per manifest entry plus nothing else
between runs (temp/backup dirs are cleaned even after failures). It is a build
artifact: delete it freely; `scripts/materialize --locked` refills it byte-identically.

## Local overrides — `scad.local.toml` (gitignored)

While hacking on a library checkout, point one entry at it instead of GitHub:

```toml
[[library]]
name = "fans"
path = "/home/me/src/openscad-libs/libraries/fans"
```

Fields: `name` (must match a `scad.toml` entry) and `path` (an existing local
directory whose **contents** replace `.scad-libs/<name>/`). The file is
gitignored; it never exists in CI. Properties:

- Overridden entries are copied verbatim from the local folder on every
  `scripts/materialize` run — including with `--offline`.
- No SHA pin: the local copy is never verified against `scad.lock`, and
  `--locked` skips it (with a notice) instead of flagging it stale. The
  recorded pin for the library stays untouched in the lock; delete
  `scad.local.toml` (or run `scripts/materialize` again) to return to it.
- An override naming an unknown library, or a `path` that is not a directory,
  exits non-zero.

## How CI uses this

`.github/workflows/validate.yml` (pull requests) runs:

```bash
scripts/materialize --locked   # store must match scad.lock exactly, or fail
make check                     # conventions + compile every project .scad
make test                      # tooling test suite
```

`--locked` is what makes CI reproducible: a manifest edit without a lock
refresh — a new entry, a changed `path`, upstream content that no longer
matches the recorded hash — fails the job and names the stale entry, instead of
compiling against surprise library content. Fix by running `scripts/materialize`
locally and committing the refreshed `scad.lock`.

`.github/workflows/render.yml` (pushes to `main`) also materializes `--locked`
before rendering, so renders always come from the pinned library content.

## Local testing of materialize itself

`scripts/materialize` accepts `--root DIR` to operate on a directory other than
this repo (manifest + lock + override + `.scad-libs/` all resolve there). The
bash tests in `tests/` use it to build hermetic fixtures from throwaway local
git repos — no network involved.
