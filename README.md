<div align="center">

# Spotlight Apps

**A source-first application collection for Spotlight X and Spotlight PE app cores**

[![Host apps](https://github.com/fluidmstr/spotlight-apps/actions/workflows/ci.yml/badge.svg)](https://github.com/fluidmstr/spotlight-apps/actions/workflows/ci.yml)
[![Status: implementation](https://img.shields.io/badge/status-implementation-blue)](docs/01-repository.md)
[![Documentation](https://img.shields.io/badge/docs-read%20the%20contracts-blue)](docs/README.md)
[![License: GPL-2.0-or-later](https://img.shields.io/badge/license-GPL--2.0--or--later-blue)](LICENSE)
[![Language: V](https://img.shields.io/badge/language-V-5d87bf)](AGENTS.md#4-language-and-provenance)
[![ABI: Windows 10 x64 22H2 19045](https://img.shields.io/badge/ABI-Windows%2010%20x64%2022H2%2019045-0078D4)](docs/01-repository.md#version-and-abi)

</div>

Spotlight Apps is a **GPL-2.0-or-later** collection of native and upstream applications for
[Spotlight X](https://github.com/fluidmstr/spotlight-x) and native app cores for
[Spotlight PE](https://github.com/fluidmstr/spotlight-pe). It is separate from the
[Spotlight NT kernel](https://github.com/fluidmstr/spotlight-nt), the shells, `sptdm`, and the
installer. Each app has a small, reviewable contract in `app.md`, reproducible provenance, app
SemVer, and an explicit acceptance test.

> **Current state:** Findit, Textrsx, and the first PE system-app slice have native host/PE-core
> source and tests. No Spotlight PE or X runtime package is claimed. Firefox and VLC remain planned
> upstream candidates.

## Spotlight PE system-app slice

The first slice targets a useful installation/recovery desktop, not a full shell. Current readiness
is recorded in each `app.md`; host behavior alone is `bootstrap`/`partial`, never PE `ready`.

| App | Purpose and boundary | Delivery | App SemVer |
|---|---|---|---|
| [Findit](apps/findit/app.md) | Local file workflows and text preview; not `explorer.exe` or a shell | Native V | `0.1.0` |
| [Textrsx](apps/textrsx/app.md) | Notepad-class `.txt`/`.md` editor; not an IDE | Native V | `0.1.0` |
| [Rsxterm](apps/rsxterm/app.md) | Bounded PE command surface and app-launch intents; not a shell/PTY | Native V | `0.1.0` |
| [Systemrsx](apps/systemrsx/app.md) | System/display/service snapshot with honest unavailable fields | Native V | `0.1.0` |
| [Taskrsx](apps/taskrsx/app.md) | Read-only process/thread snapshot; no kill/debug path | Native V | `0.1.0` |
| [Sppm](apps/sppm/app.md) | GPT/MBR inspect, plan, and confirmed file-image apply | Native V | `0.1.0` |
| [Diskrsx](apps/diskrsx/app.md) | Read-only disk and volume diagnostics | Native V | `0.1.0` |
| [Settingsrsx](apps/settingsrsx/app.md) | Reversible file-backed PE preferences | Native V | `0.1.0` |
| [Calcrsx](apps/calcrsx/app.md) | Safe arithmetic with locale-aware decimals | Native V | `0.1.0` |
| [Clockrsx](apps/clockrsx/app.md) | Clock, calendar, and testable timer | Native V | `0.1.0` |
| [Charmaprsx](apps/charmaprsx/app.md) | Unicode scalar, UTF-8, and curated-name inspector | Native V | `0.1.0` |

The PE ownership boundary and evidence ladder are in
[`docs/10-pe-system-apps.md`](docs/10-pe-system-apps.md) and
[ADR-0001](docs/adr/0001-pe-system-app-profile.md). `spotlight-pe` still owns `sptdm`, rendering,
input, freestanding payloads, installer integration, and image publication.

## Core upstream applications

| Priority | App | Purpose and boundary | Delivery | License | Platform gate |
|---|---|---|---|---|---|
| **P1** | [Firefox](apps/firefox/app.md) | Preferred unmodified upstream browser; not the OS shell | Upstream | MPL-2.0; separate Mozilla trademark rules | Win32/PE, processes/threads, networking, TLS, GUI |
| **P1** | [VLC](apps/vlc/app.md) | Preferred unmodified upstream media player; not a media center or shell | Upstream | GPL-2.0 application; component licenses, commonly LGPL | Win32/PE, GUI, audio/video output, demux/decode, timing |

The default image excludes Widevine and other proprietary DRM. Mozilla's official terms allow
optional third-party content-decryption modules to be downloaded; Spotlight Apps does not fetch or
bundle them in the default image. Protected media that requires them is reported as unsupported.

The remaining utility catalog and phased plan are in
[`docs/04-utility-apps.md`](docs/04-utility-apps.md) and
[`docs/08-roadmap.md`](docs/08-roadmap.md). The complete application, system-app, service and
platform catalog is in [`CATALOG.md`](CATALOG.md).

## Repository contract

```text
spotlight-apps/
├─ apps/
│  └─ <name>/
│     ├─ <name>.exe   # generated; ignored by Git
│     ├─ build/        # generated; ignored by Git
│     ├─ upstream/     # fetch/cache; ignored by Git
│     ├─ src/          # native source, adapters, patches, provenance
│     ├─ VERSION       # app SemVer MAJOR.MINOR.PATCH
│     └─ app.md        # required app contract
├─ docs/
├─ mk/
│  ├─ apps.txt        # ordered host/PE-core registry
│  ├─ build.vsh       # build/test/format/validation dispatcher
│  └─ validate.v      # contract and SemVer checks
├─ .github/
├─ AGENTS.md
├─ LICENSE
├─ NOTICE.md
└─ VERSION
```

`apps/<name>/<name>.exe` is the canonical generated executable. The shorthand `/.exe` means
`/<name>.exe`; it is not a literal filename.

`app.md` paths are app-relative: `entry` is the generated executable such as `findit.exe`, `source`
is `src/`, and `upstream` is a URL or `null`. App-local `build/` and `upstream/` directories are
caches. Releases, rather than the Git repository, may carry compliant binaries with their source,
notices, and provenance.

## Non-goals

- Implementing or changing Spotlight NT kernel, ABI, `sptdm`, shells, or the installer.
- Shipping Microsoft binaries, leaked sources, fonts, hives, ISOs, or binary patches.
- Making Firefox, VLC, or a host utility appear runnable before its platform gates pass.
- Re-licensing upstream code or inventing an upstream "or later" grant.
- Bundling Widevine or proprietary DRM in the default image.
- Translating upstream C/C++ applications into V; native code is V, while upstream/adapters retain
  their original language and provenance.
- Building an app store, package manager, antivirus, full desktop shell, or system cleaner.

## Roadmap summary

1. **PE P0 — system-app cores:** contracts, SemVer, host tests, safe storage behavior, and honest
   snapshot/config tools for the proof desktop.
2. **PE runtime acceptance:** bounded adapters, `sptdm` surfaces, fixed image launch, input/cancel
   behavior, logs, and clean shutdown.
3. **P1/P2 — X and broader utilities:** Settings/Task/Rsxterm GUI depth, Calc/Snip, media, archive,
   registry, disk, clock, font tools, and evidence-backed Firefox/VLC packaging decisions.
4. **Release readiness:** actual platform pins and compliant binary/source bundles, notices, SBOMs,
   hashes, and reproducibility evidence.

There are no date-based promises. A blocked platform capability keeps the affected app `planned` or
`blocked`; it does not become a fake success stub.

## Quick start

```bash
git clone https://github.com/fluidmstr/spotlight-apps.git
cd spotlight-apps

v run mk/build.vsh -- validate
v run mk/build.vsh -- all
v run mk/build.vsh -- test-apps
v run mk/build.vsh -- smoke
v run mk/build.vsh -- fmt
```

Binaries are written to ignored `build/bin/`. Running `build/bin/findit.exe` opens the interactive
console; commands are entered directly without a `findit` prefix. Every implemented app supports
`--help` and `--version`.

1. Read [`AGENTS.md`](AGENTS.md), especially the subagent budget, legal rules, and role boundaries.
2. Read the [app contract](docs/02-app-contract.md) and [licensing policy](docs/06-licensing.md).
3. Use the [app proposal template](.github/ISSUE_TEMPLATE/app-proposal.md) for new apps.
4. Use the [PR template](.github/PULL_REQUEST_TEMPLATE.md) for source or documentation changes.

Native host builds use `mk/build.vsh`. A Spotlight PE/X integration PR must add the platform
adapter and runtime acceptance scenario; a host binary alone is not `ready`.

## Version, pins, and links

The collection uses `10.0.19045.<REVISION>[-dev]`; root `VERSION` is the source of truth. The current
development version is `10.0.19045.1-dev`. Each implemented app independently uses SemVer
`MAJOR.MINOR.PATCH` in its app-relative `VERSION`.

Observed platform pins, verified on 2026-11-29:

- Spotlight NT: `84bd91e7f38c8992bc8904702817a81678b68751`
- Spotlight X: `52218041e087d0b2604e319bfcb0ae15304d6398`
- Spotlight PE: `d894fae968ed8ab0beae33734d041947871c0521`

These pins identify observed `origin/main` commits, not verified app compatibility. Upstream
Firefox/VLC revisions remain unselected while the apps are `planned`.

- [Documentation index](docs/README.md)
- [Repository and platform pins](docs/01-repository.md)
- [Application contract](docs/02-app-contract.md)
- [PE system-app profile](docs/10-pe-system-apps.md)
- [Build and release policy](docs/05-build-release.md)
- [Licensing](docs/06-licensing.md) · [License text](LICENSE) · [Notices](NOTICE.md)
- [Spotlight X](https://github.com/fluidmstr/spotlight-x) ·
  [Spotlight PE](https://github.com/fluidmstr/spotlight-pe) ·
  [Spotlight NT](https://github.com/fluidmstr/spotlight-nt)

Spotlight Apps is an independent project and is not affiliated with Microsoft, Mozilla, or VideoLAN.
Upstream names and trademarks remain the property of their owners.
