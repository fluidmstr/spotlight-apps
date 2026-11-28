# Repository, platform pins, and version

Status: draft · date: 2026-11-28 · owner: `arch`
Related documents: [`README.md`](../README.md), [`AGENTS.md`](../AGENTS.md), [`02-app-contract.md`](02-app-contract.md), [`05-build-release.md`](05-build-release.md)

## 1. Purpose and boundary

Spotlight Apps is the GPL-2.0-or-later application collection for
[Spotlight X](https://github.com/fluidmstr/spotlight-x). It is separate from
[Spotlight NT](https://github.com/fluidmstr/spotlight-nt) and from the OS shell.

| This repository owns | Another repository owns |
|---|---|
| App contracts, native app source, upstream adapters, provenance | Kernel, syscall ABI, boot chain, drivers |
| App acceptance scenarios and status evidence | Win32/PE loader, services, GUI, shell, distribution image |
| App notices, source bundles, SBOMs, release packages | Platform capability implementation and kernel/X release policy |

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
│     └─ app.md        # required app contract
├─ docs/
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
`source` is `src/`, and `upstream` is an upstream URL or `null`.

Generated `.exe` files, `build/` directories, and `upstream/` caches are ignored. Compliant release
assets may carry binaries, but each binary package must carry its corresponding source and notices as
required by its license.

### Current app catalog

All catalog entries are `planned`; no implementation or runtime result is implied.

- Core: [`findit`](../apps/findit/app.md), [`textrsx`](../apps/textrsx/app.md),
  [`firefox`](../apps/firefox/app.md), [`vlc`](../apps/vlc/app.md).
- Utilities: `settingsrsx`, `taskrsx`, `termrsx`, `calcrsx`, `sniprsx`, `paintrsx`, `archiversx`,
  `viewrsx`, `charmaprsx`, `regeditrsx`, `diskrsx`, `clockrsx`, and `fontviewrsx`.

See [`03-core-apps.md`](03-core-apps.md) and [`04-utility-apps.md`](04-utility-apps.md) for product
boundaries. Findit is a local Finder-inspired explorer, not `explorer.exe` or a shell. Textrsx is a
Notepad-class `.txt`/`.md` writer, not an IDE.

## 3. Platform pin registry

A platform pin is a full, observed commit ID, not a branch name or a guessed abbreviation. Pins record
the code baseline used for integration or release testing; they do not prove compatibility.

The following values were read from the checked-out repository HEADs on 2026-11-28:

| Platform | Commit pin | Evidence scope |
|---|---|---|
| Spotlight NT | `f2c6daed3134858d6da49d566211464327083118` | Observed HEAD only; no app integration claim |
| Spotlight X | `26d8b2dd93fa378e3a7cade964e1cef969832b60` | Observed HEAD only; uncommitted worktree content is not included |

Rules:

1. Record only IDs verified with the source repository; never invent a hash.
2. A pin update is a separate, focused change with the tested image/app versions and evidence.
3. If a required platform capability is absent, leave the affected app `planned` or `blocked`.
4. Upstream Firefox/VLC revisions are separate app pins. They are unselected while those apps remain
   `planned`; no upstream hash is implied by the platform pins.

## 4. Version and ABI

`VERSION` is the source of truth. The shared scheme is **`YY.SEMVER.BUILD.0.1[-dev]`**:

| Field | Meaning |
|---|---|
| `YY` | Last two digits of the year |
| `SEMVER` | API/ABI major line, a single integer |
| `BUILD` | Four-digit build number, `1000..9999` |
| `0.1` | Fixed minor/patch tail |
| `-dev` | Optional development suffix; removed for a reviewed release |

Current value: `26.1.4280.0.1-dev`. The corresponding release tag would be
`v26.1.4280.0.1` after a reviewed release change removes the suffix.

The ABI baseline is **Windows 10 x64 22H2 build 19045**. Only an ADR in Spotlight NT can change that
baseline; this collection follows it. App status evidence must name the ABI and both platform pins.

## 5. Repository status and evidence

This is a documentation bootstrap. Planned `app.md` files establish intent and acceptance criteria,
not working software. The repository does not claim an application-readiness percentage.

Evidence required before `ready` includes:

- a valid `app.md` and pinned dependencies;
- a reproducible first acceptance test and all app-specific required scenarios;
- the fixed Spotlight X image, app version, ABI, and NT/X commits;
- expected and observed output/logs and exit codes;
- a negative check showing the test fails without the implementation or fix;
- source, notices, and release metadata appropriate to the delivery track.

See [`02-app-contract.md`](02-app-contract.md) for status transitions and
[`05-build-release.md`](05-build-release.md) for release gates.
