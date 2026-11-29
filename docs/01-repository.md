# Repository, platform pins, and version

Status: draft · date: 2026-11-29 · owner: `arch`
Related documents: [`README.md`](../README.md), [`AGENTS.md`](../AGENTS.md),
[`02-app-contract.md`](02-app-contract.md), [`05-build-release.md`](05-build-release.md),
[`10-pe-system-apps.md`](10-pe-system-apps.md)

## 1. Purpose and boundary

Spotlight Apps is the GPL-2.0-or-later application collection for
[Spotlight X](https://github.com/fluidmstr/spotlight-x) and native app cores for
[Spotlight PE](https://github.com/fluidmstr/spotlight-pe). It is separate from
[Spotlight NT](https://github.com/fluidmstr/spotlight-nt), the shells, `sptdm`, and the installer.

| This repository owns | Another repository owns |
|---|---|
| App contracts, native app source, PE-core logic, upstream adapters, provenance | Kernel, syscall ABI, boot chain, drivers |
| App acceptance scenarios and status evidence | Win32/PE loader, services, GUI, shell, `sptdm`, distribution image |
| App notices, source bundles, SBOMs, release packages | Platform capability implementation and NT/X/PE release policy |

Do not edit sibling repositories from this working tree. Propose the platform change there, then
record the resulting commit pin here. An app must not hide a missing platform API behind a success
stub or an application patch.

## 2. Canonical layout

```text
spotlight-apps/
├─ apps/
│  └─ <name>/
│     ├─ <name>.exe   # generated; ignored by Git
│     ├─ build/        # generated; ignored by Git
│     ├─ upstream/     # fetch/cache; ignored by Git
│     ├─ src/          # native source, adapters, patches, provenance
│     ├─ VERSION       # implemented app SemVer MAJOR.MINOR.PATCH
│     └─ app.md        # required app contract
├─ docs/
├─ mk/
│  ├─ apps.txt        # ordered host/PE-core build registry
│  ├─ build.vsh       # build/test/format/validation dispatcher
│  └─ validate.v      # contract and SemVer validation
├─ .github/
├─ AGENTS.md
├─ LICENSE
├─ NOTICE.md
└─ VERSION
```

`apps/<name>/<name>.exe` is the canonical generated executable. The shorthand `/.exe` means
`/<name>.exe`; it is not a literal filename. Installed image paths, when needed, are packaging metadata
rather than a reason to change the repository artifact name.

Inside `app.md`, paths are app-relative: `entry` is the generated executable such as `findit.exe`,
`source` is `src/`, and `upstream` is a URL or `null`.

Generated `.exe` files, `build/` directories, and `upstream/` caches are ignored. Compliant release
assets may carry binaries, but each binary package must carry its corresponding source and notices as
required by its license.

### Current app catalog

Findit, Textrsx, and the first PE system-app slice have native host/PE-core source. Firefox, VLC, and
the remaining utility contracts are still `planned`. A host build is not a PE/X runtime result.

- Core: [`findit`](../apps/findit/app.md), [`textrsx`](../apps/textrsx/app.md),
  [`firefox`](../apps/firefox/app.md), [`vlc`](../apps/vlc/app.md).
- PE system utilities: `rsxterm`, `systemrsx`, `taskrsx`, `sppm`, `diskrsx`, `settingsrsx`,
  `calcrsx`, `clockrsx`, and `charmaprsx`.
- Other utilities: `sniprsx`, `paintrsx`, `archiversx`, `viewrsx`, `regeditrsx`, and `fontviewrsx`.

See [`03-core-apps.md`](03-core-apps.md), [`04-utility-apps.md`](04-utility-apps.md), and
[`10-pe-system-apps.md`](10-pe-system-apps.md) for product boundaries. Findit is a local
Finder-inspired explorer, not `explorer.exe` or a shell. Textrsx is a Notepad-class `.txt`/`.md`
writer, not an IDE.

## 3. Platform pin registry

A platform pin is a full, observed commit ID, not a branch name or a guessed abbreviation. Pins record
the code baseline used for integration or release testing; they do not prove compatibility.

The following values were verified on 2026-11-29:

| Platform | Commit pin | Evidence scope |
|---|---|---|
| Spotlight NT | `84bd91e7f38c8992bc8904702817a81678b68751` | Observed `origin/main`; uncommitted worktree content is excluded |
| Spotlight X | `52218041e087d0b2604e319bfcb0ae15304d6398` | Observed `origin/main`; submodule/worktree content is excluded |
| Spotlight PE | `d894fae968ed8ab0beae33734d041947871c0521` | Observed `origin/main`; later local commits are excluded |

Rules:

1. Record only IDs verified with the source repository; never invent a hash.
2. A pin update is a separate, focused change with the tested image/app versions and evidence.
3. If a required platform capability is absent, leave the affected app `planned` or `blocked`.
4. Upstream Firefox/VLC revisions are separate app pins. They are unselected while those apps remain
   `planned`; no upstream hash is implied by the platform pins.

## 4. Version and ABI

### Collection version

Root `VERSION` is the source of truth. The shared scheme is **`10.0.19045.<REVISION>[-dev]`**:

| Field | Meaning |
|---|---|
| `YY` | Last two digits of the year |
| `SEMVER` | API/ABI major line, a single integer |
| `BUILD` | Four-digit build number, `1000..9999` |
| `0.1` | Fixed minor/patch tail |
| `-dev` | Optional development suffix; removed for a reviewed release |

Current value: `10.0.19045.1-dev`. The corresponding release tag would be
`v10.0.19045.1` after a reviewed release change removes the suffix.

### App SemVer

Every implemented app has an app-relative `VERSION` containing stable SemVer
`MAJOR.MINOR.PATCH`. The first native PE-core slice is `0.1.0`.

- MAJOR: incompatible app contract or persisted-data change.
- MINOR: backward-compatible app capability.
- PATCH: backward-compatible fix.
- App SemVer does not replace the collection version or change the platform ABI.
- `app.md` records the app SemVer in its body; the nine-key frontmatter schema is unchanged.
- Source embeds its app `VERSION` at compile time, and CLIs expose `--version`.

The ABI baseline is **Windows 10 x64 22H2 build 19045**. Only an ADR in Spotlight NT can change that
baseline; this collection follows it. Runtime status evidence must name the ABI and applicable
NT/X/PE pins.

## 5. Repository status and evidence

The repository contains native host/PE-core sources and planned contracts. It does not claim an
application-readiness percentage or a complete PE desktop.

Evidence required before `ready` includes:

- a valid `app.md`, app SemVer, and pinned dependencies;
- a reproducible first acceptance test and all app-specific required scenarios;
- the fixed Spotlight PE or X image, collection/app versions, ABI, and platform commits;
- expected and observed output/logs and exit codes;
- a negative check showing the test fails without the implementation or fix;
- source, notices, and release metadata appropriate to the delivery track.

See [`02-app-contract.md`](02-app-contract.md) for status transitions and
[`05-build-release.md`](05-build-release.md) for release gates.
