# Build and release policy

Status: draft · date: 2026-11-29 · owner: `release`, `qa`, and app maintainers
Related documents: [`01-repository.md`](01-repository.md),
[`02-app-contract.md`](02-app-contract.md), [`06-licensing.md`](06-licensing.md),
[`../AGENTS.md`](../AGENTS.md)

## 1. Current state

The repository has native host/PE-core source for Findit, Textrsx, and the first PE system-app
slice, plus planned contracts for the remaining catalog. `mk/build.vsh` builds registered host
binaries, validates contracts/SemVer, and runs tests. No Spotlight PE or X runtime package is
verified yet.

Do not invent a build command, download an unpinned upstream revision, or describe a host-side unit
test as a Spotlight X runtime result.

## 2. Source and pin preparation

Before any app build:

1. Validate `apps/<name>/app.md` against [`02-app-contract.md`](02-app-contract.md).
2. Record the collection `VERSION`, app SemVer, ABI, and actual full NT/X/PE commit pins.
3. For native apps, confirm V is the implementation language and all dependencies have provenance.
4. For upstream apps, select an immutable full upstream commit and record its repository URL,
   revision, license, and retrieval method.
5. Verify a publisher checksum or signature when available and record the result.
6. Fetch into an ignored cache. Do not commit `upstream/`, archives, or downloaded binaries.
7. Preserve upstream notices. If modification is unavoidable, stop for an ADR, patch journal, and
   review before building a fork.

Firefox and VLC remain unbuildable as Spotlight applications until their required X capabilities
exist. A packaging feasibility study may inspect imports and document blockers, but it is not a
runnable claim.

## 3. Build tracks

### Native V apps

- Project-authored application code is V and GPL-2.0-or-later.
- Keep native source in the app-relative `src/` directory (repository path `apps/<name>/src/`).
- In `app.md`, `source` remains `src/`; `entry` is the app-relative generated executable such as
  `findit.exe`; `upstream` is a URL or `null`.
- C/C++ is not a shortcut for native app logic. It is allowed only for upstream
  projects or necessary upstream adapters with recorded provenance and license.
- The app build must use pinned toolchain versions and document its host prerequisites.
- Generated outputs go to ignored `build/` and `apps/<name>/<name>.exe`.

### PE-core profile

- PE-core modules use V and deterministic fixtures/snapshots when NT services are not available.
- A host executable is not a freestanding PE payload. `spotlight-pe` owns bounded-memory adapters,
  syscall access, `sptdm` surfaces, payload assembly, and image publication.
- Destructive storage behavior requires exact target confirmation, a journal, backup, and read-back
  verification. Physical-device and filesystem-format paths remain outside this profile.
- See [ADR-0001](adr/0001-pe-system-app-profile.md) and
  [`10-pe-system-apps.md`](10-pe-system-apps.md).

### Upstream apps

- Prefer unmodified upstream source builds for Firefox and VLC. Keep adapters,
  source locks, patches and provenance in the app-relative `src/` tree; fetched
  upstream source stays in the ignored cache.
- Firefox source and official executable distributions are MPL-2.0, with separate Mozilla trademark
  rules. Preserve the exact upstream revision and source availability information.
- VLC's upstream `COPYING` identifies the application as **GPL-2.0**. Do not label it
  GPL-2.0-or-later. Included libraries and modules keep their own licenses, commonly LGPL.
- A patched build is a fork: it requires an ADR, patch journal, exact upstream revision, change
  notices, and new acceptance evidence.
- Never patch or rewrite an upstream binary.

## 4. Generated outputs and Git

The canonical repository artifact is:

```text
apps/<name>/<name>.exe
```

It is generated and ignored. App-local `build/` and `upstream/` directories are also ignored. Git
stores source, `app.md`, patches, provenance, and test scenarios—not executables or caches.

A release asset is different from a tracked repository file. It may contain a compliant executable,
but only with the source and notices required for that executable and its components.

## 5. Validation and status

For each build, record:

- toolchain and dependency versions;
- source revisions and hashes;
- build configuration and command output;
- generated artifact SHA-256;
- fixed target PE or X image, app SemVer, collection version, NT/X/PE commits, and ABI;
- first acceptance test and all required app scenarios;
- expected and observed logs, output, and exit codes;
- known unsupported APIs/features and negative-control evidence.

A host build or unit test may support `bootstrap` or `partial`; it does not
establish PE or X `ready`. Status advances follow
[`02-app-contract.md`](02-app-contract.md). Missing platform capabilities produce
`blocked` or an honest error, never a success stub.

## 6. Release gates

A release is blocked until all applicable checks pass:

- [ ] `VERSION` has the reviewed release value and no `-dev` suffix.
- [ ] Every included app has a valid `app.md`; no `planned`, `partial`, or
      unresolved `blocked` app is presented as ready.
- [ ] NT/X/PE pins applicable to the target are actual full commits and name the tested baseline.
- [ ] The ABI is Windows 10 x64 22H2 build 19045, unless an accepted NT ADR changed it.
- [ ] The app runs on the pinned PE or X image and passes its acceptance scenarios.
- [ ] Firefox has the required Win32, network, GUI, process/thread, TLS, and certificate behavior.
- [ ] VLC has the required Win32, GUI, audio/video output, demuxer/decoder, and timing behavior.
- [ ] No Microsoft binary, leaked source, binary patch, or proprietary DRM is included.
- [ ] The default image excludes Widevine and other proprietary DRM and does not fetch them at
      runtime.
- [ ] Every third-party component has a license, source location/revision, and notice.
- [ ] GPL/MPL/LGPL source and relinking obligations are satisfied.
- [ ] Mozilla and VideoLAN trademark requirements are met; no endorsement is implied.
- [ ] An SBOM and SHA-256 manifest cover every release file.
- [ ] Two independent builds reproduce the same artifact hashes, or every difference is documented
      and approved.
- [ ] Signing and publication follow the project release-key policy.

## 7. Release package contents

Each app package must be self-contained enough to meet its licenses:

```text
<app>-<version>-<abi>/
├─ <name>.exe
├─ NOTICE.md
├─ LICENSES/
├─ SOURCES/                 # complete corresponding source where required
├─ BUILD/                   # scripts, configuration, and interface definitions
├─ SBOM.*
├─ SHA256SUMS
├─ SOURCE-OFFER.md          # when a valid written-offer route is used
└─ PATCH-JOURNAL.md         # required for a fork
```

Do not use a generic `NOTICE.md` as a substitute for source. For GPL-2.0 binaries, provide complete
corresponding source or a valid written offer meeting GPL section 3. For MPL-2.0 covered software,
provide the required source availability information and materials. For LGPL components, provide the
source and relinking information/materials required by their licenses.

## 8. Release procedure

1. Freeze app and platform pins in a focused change.
2. Build from clean, ignored caches using the pinned toolchain.
3. Run the acceptance and negative-control scenarios on the fixed image.
4. Generate source bundles, notices, SBOM, and hashes.
5. Reproduce the build independently and compare hashes.
6. Review licensing, trademarks, app status, and platform blockers.
7. Remove `-dev` only in the reviewed release change.
8. Tag `v<VERSION>` and publish binary, source, notice, and manifest assets together.
9. Record release evidence and known limitations; do not imply unsupported DRM or media works.

## 9. Host/PE-core commands

```text
v run mk/build.vsh -- validate
v run mk/build.vsh -- version
v run mk/build.vsh -- list
v run mk/build.vsh -- test-apps
v run mk/build.vsh -- smoke
v run mk/build.vsh -- fmt
v run mk/build.vsh -- all
```

`mk/apps.txt` is the ordered registry. A new implemented app is added only with `src/`, `app.md`,
and a SemVer `VERSION`; generated binaries remain under ignored `build/bin/`.

## 10. Change and review rules

- One topic per PR; target no more than 600 lines of meaningful change.
- Keep app behavior, platform pins, upstream revisions, and release metadata in focused changes.
- Include goal, verification, risks, and what is not done.
- Include DCO sign-off and use the [PR template](../.github/PULL_REQUEST_TEMPLATE.md).
- An app, ABI, fork, license, or release-gate change requires the relevant owner and `arch` review.
