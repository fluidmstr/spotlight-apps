<div align="center">

# Spotlight Apps

**A source-first application collection for Spotlight X**

[![Status: bootstrap](https://img.shields.io/badge/status-bootstrap-blue)](docs/01-repository.md)
[![Documentation](https://img.shields.io/badge/docs-read%20the%20contracts-blue)](docs/README.md)
[![License: GPL-2.0-or-later](https://img.shields.io/badge/license-GPL--2.0--or--later-blue)](LICENSE)
[![Language: V](https://img.shields.io/badge/language-V-5d87bf)](AGENTS.md#4-language-and-provenance)
[![ABI: Windows 10 x64 22H2 19045](https://img.shields.io/badge/ABI-Windows%2010%20x64%2022H2%2019045-0078D4)](docs/01-repository.md#version-and-abi)

</div>

Spotlight Apps is a **GPL-2.0-or-later** collection of native and upstream applications for
[Spotlight X](https://github.com/fluidmstr/spotlight-x). It is separate from the
[Spotlight NT kernel](https://github.com/fluidmstr/spotlight-nt) and from the OS shell. Each app has a
small, reviewable contract in `app.md`, reproducible provenance, and an explicit acceptance test.

> **Current state:** console-first Findit and Textrsx source/tests are in progress.
> No Spotlight X runtime package is claimed. Firefox and VLC remain planned upstream candidates.

## Core app table

Findit and Textrsx are **bootstrap** console-first apps. Firefox and VLC are **planned**.
P0/P1 describe delivery order, not readiness. Native apps use V; upstream apps
are preferred unmodified.

| Priority | App | Purpose and boundary | Delivery | License | Platform gate |
|---|---|---|---|---|---|
| **P0** | [Findit](apps/findit/app.md) | Finder-inspired local file explorer with Windows workflows; not `explorer.exe` or a shell | Native V | GPL-2.0-or-later | Win32/PE, GUI, writable filesystem, file associations |
| **P0** | [Textrsx](apps/textrsx/app.md) | Notepad-class `.txt`/`.md` writer; not an IDE or Markdown renderer | Native V | GPL-2.0-or-later | Win32/PE, GUI, file I/O, file associations |
| **P1** | [Firefox](apps/firefox/app.md) | Preferred unmodified upstream browser; not the OS shell | Upstream | MPL-2.0; separate Mozilla trademark rules | Win32/PE, processes/threads, networking, TLS, GUI |
| **P1** | [VLC](apps/vlc/app.md) | Preferred unmodified upstream media player; not a media center or shell | Upstream | Application: GPL-2.0; included libraries/modules keep their own licenses, commonly LGPL | Win32/PE, GUI, audio/video output, demux/decode, timing |

The default image excludes Widevine and other proprietary DRM. Mozilla's official terms allow
optional third-party content-decryption modules to be downloaded; Spotlight Apps does not fetch or
bundle them in the default image. Protected media that requires them is reported as unsupported.

The utility catalog and phased plan are in [`docs/04-utility-apps.md`](docs/04-utility-apps.md) and
[`docs/08-roadmap.md`](docs/08-roadmap.md). The complete application, system-app, service and
platform catalog is in [`CATALOG.md`](CATALOG.md). Rsxterm, encoding support, custom
themes, Spotlight X
(Windows 10 reference) and Spotlight Neo (macOS 14+ inspired) are planned in
[`docs/09-rsxterm-and-themes.md`](docs/09-rsxterm-and-themes.md).

## Repository contract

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

`apps/<name>/<name>.exe` is the canonical generated executable. The shorthand
`/.exe` in a proposal or
manifest means `/<name>.exe`; it is not a literal filename.

`app.md` paths are app-relative: `entry` is a generated executable such as `findit.exe`, `source` is
`src/`, and `upstream` is an upstream URL or `null`. App-local `build/` and
`upstream/` directories are
caches. Releases, rather than the Git repository, may carry compliant binaries with their source,
notices, and provenance.

## Non-goals

- Implementing or changing the Spotlight NT kernel, ABI, or OS shell.
- Shipping Microsoft binaries, leaked sources, fonts, hives, ISOs, or binary patches.
- Making Firefox, VLC or another app appear runnable before its platform gates pass.
- Re-licensing upstream code or inventing an upstream "or later" grant.
- Bundling Widevine or proprietary DRM in the default image.
- Translating upstream C/C++ applications into V; native code is V, while upstream/adapters retain
  their original language and provenance.
- Building an app store, package manager, antivirus, full desktop shell, or system cleaner.

## Roadmap summary

1. **P0 — contracts and local-work slice:** validate all app contracts, then implement Textrsx and
   Findit text/file workflows with safe save, navigation, and association behavior.
2. **P1 — utilities and upstream feasibility:** deliver Settings, Task, Rsxterm,
   Calc and Snip; produce
   evidence-backed Firefox/VLC packaging decisions without implying runtime support.
3. **P2 — broader utilities:** add media, archive, registry, disk, clock and font
   tools behind the
   same safety and acceptance gates.
4. **Release readiness:** record actual NT/X pins and produce compliant binary/source bundles,
   notices, SBOMs, hashes, and reproducibility evidence.

There are no date-based promises. A blocked platform capability keeps the affected app `planned` or
`blocked`; it does not become a fake success stub. Full gates are in
[`docs/08-roadmap.md`](docs/08-roadmap.md).

## Quick start

```bash
git clone https://github.com/fluidmstr/spotlight-apps.git
cd spotlight-apps

v run mk/build.vsh -- all
v run mk/build.vsh -- test-apps
```

Binaries are written to ignored `build/bin/`. Running `build/bin/findit.exe` opens the
interactive console; commands are entered directly without a `findit` prefix.

1. Read [`AGENTS.md`](AGENTS.md), especially the subagent budget, legal rules, and role boundaries.
2. Read the [app contract](docs/02-app-contract.md) and [licensing policy](docs/06-licensing.md).
3. Open an [app proposal](.github/ISSUE_TEMPLATE/app-proposal.md) with a measurable first acceptance
   test.
4. Use the [PR template](.github/PULL_REQUEST_TEMPLATE.md) for the first source or documentation PR.

Native console builds use `mk/build.vsh`. The first Spotlight X integration PR must add the
platform adapter and runtime acceptance scenario; a host binary alone is not `ready`.

## Version, pins, and links

The collection uses `YY.SEMVER.BUILD.0.1[-dev]`; `VERSION` is the source of truth. The current
development version is `26.1.4280.0.1-dev`. The ABI target is **Windows 10 x64 22H2 build 19045**.

Initial observed platform pins, read from repository HEADs on 2026-11-28:

- Spotlight NT: `537ce32ec8162c9cd1e2a4041d38aa5c514eea97`
- Spotlight X: `50f04f60095e2fa0b4b726b5988dc868cef6d552`

These pins identify observed code baselines, not verified app compatibility. Upstream Firefox/VLC
revisions remain unselected while the apps are `planned`.

- [Documentation index](docs/README.md)
- [Repository and platform pins](docs/01-repository.md)
- [Application contract](docs/02-app-contract.md)
- [Build and release policy](docs/05-build-release.md)
- [Licensing](docs/06-licensing.md) · [License text](LICENSE) · [Notices](NOTICE.md)
- [Spotlight X](https://github.com/fluidmstr/spotlight-x) ·
  [Spotlight NT](https://github.com/fluidmstr/spotlight-nt)

Spotlight Apps is an independent project and is not affiliated with Microsoft, Mozilla, or VideoLAN.
Upstream names and trademarks remain the property of their owners.
