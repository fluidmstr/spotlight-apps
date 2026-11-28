# AGENTS.md — Spotlight Apps

Status: draft · date: 2026-11-28 · owner: architect (`arch`, coordination) and app maintainers
Related documents: [`README.md`](README.md), [`docs/README.md`](docs/README.md),
[`docs/02-app-contract.md`](docs/02-app-contract.md),
[`docs/05-build-release.md`](docs/05-build-release.md),
[`docs/06-licensing.md`](docs/06-licensing.md)

> Rules for everyone who changes this repository: humans and AI agents.
> This is the application collection for Spotlight X, not the kernel and not the OS shell.

## Subagent budget — hard rule

**Hard total maximum: 4 subagents spawned per session, including cancelled or failed subagents.
Keep at most 3 active subagents at once. When 3 are active, wait for at least one to complete or be
cancelled before spawning another. Rate limits are not a reason to bypass this budget.**

A completed slot does not reset the per-session total. Keep parallel work inside
these limits even when a task is urgent or a provider is throttled.

## 0. Scope and boundaries

| In scope | Out of scope |
|---|---|
| `apps/<name>/app.md` | Spotlight NT kernel, syscall, boot, drivers, and kernel ABI changes |
| Native app source in `apps/<name>/src/` | Spotlight X shell, window manager, services, and distribution integration |
| Upstream adapters, patches, provenance, and acceptance tests | Microsoft binaries, leaked sources, decompiler output, or binary patching |
| Collection documentation, notices, release metadata | Changing another repository from this working tree |

Make kernel changes in `spotlight-nt`; make userland/shell changes in `spotlight-x`. This repository
records the resulting NT/X commit pins; it does not edit those repositories.

Inherited rules come from
[`spotlight-x/AGENTS.md`](https://github.com/fluidmstr/spotlight-x/blob/main/AGENTS.md) and
[`spotlight-nt/AGENTS.md`](https://github.com/fluidmstr/spotlight-nt/blob/main/AGENTS.md). Their legal,
ABI, testing, documentation, versioning, review, and handoff requirements apply unless this document
refines them for applications. If a kernel ABI and an app requirement conflict, escalate to `arch`;
do not resolve it with a local workaround.

## 1. Repository state and layout

This repository begins as a documentation-only bootstrap. `apps/` is introduced by the first app PR.
The canonical layout is:

```text
apps/<name>/
├─ <name>.exe   # generated and Git-ignored
├─ build/        # generated and Git-ignored
├─ upstream/     # fetched cache and Git-ignored
├─ src/          # native source, adapters, patches, provenance
└─ app.md        # required, reviewed contract
```

The shorthand `/.exe` means `/<name>.exe`; normalize it before writing `app.md`. Do not commit
`.exe`, `build/`, or `upstream/` cache contents. Release assets may contain compliant binaries, but
must also carry the required source, notices, and provenance.

## 2. App contract

Every app requires `apps/<name>/app.md` with these frontmatter keys:

`id`, `name`, `kind`, `status`, `entry`, `source`, `license`, `delivery`, `upstream`.

Paths in an `app.md` are app-relative: `entry` is the generated executable such as `findit.exe`, and
`source` is `src/`. `upstream` is an upstream URL or `null`.

The body must contain, in this order:

1. a one-line declaration;
2. purpose;
3. non-goals;
4. dependencies;
5. the first acceptance test.

Allowed statuses are exactly `planned`, `bootstrap`, `partial`, `ready`, and `blocked`. Do not use
`ready` because an app merely starts. See
[`docs/02-app-contract.md`](docs/02-app-contract.md) for the schema, examples,
and status exit criteria.

## 3. Hard prohibitions

| Prohibited | Required alternative |
|---|---|
| Microsoft `.exe/.dll/.sys/.mui`, hives, ISOs, fonts, or Microsoft PDBs | Public documentation and independently written implementation |
| Windows, WRK, or leaked source fragments, including comments | Clean-room work from public specifications |
| Decompiler-derived code or circumventing protection | Lawful compatibility work with clean-room provenance |
| Patching a binary to make it run | Fix the platform or keep the app honestly blocked |
| Copying upstream code without its license and provenance | Preserve headers, notices, revision, and source location |
| GPL code under an incompatible license | License review and an ADR before integration |
| Success stubs or fabricated compatibility claims | Honest errors, blocked status, and coverage evidence |
| Widevine or proprietary DRM in the default image | Default DRM-free upstream build |
| Committing generated executables or caches | Manifests, local ignored outputs, and compliant release assets |

Public Microsoft documentation is allowed. Wine/ReactOS may be used as sources of knowledge with
rewriting and attribution. Any copied third-party code needs its original notices and a recorded
license before review.

## 4. Language and provenance

- Project-native application code is **V**.
- C/C++ is allowed only for unmodified upstream projects or necessary upstream adapters. Record why
  it is required, its exact source revision, license, modifications, and build boundary.
- Do not rewrite Firefox or VLC into V and call it upstream.
- All identifiers, comments, documentation, patch journals, and test evidence are in English.
- Native code uses `snake_case` functions/files and `PascalCase` types. Run `v fmt` where V source
  exists; CI must verify formatting when an implementation PR adds V.
- No global `unsafe`, disabled checks, or “clever” workarounds in compatibility-sensitive paths.

Every dependency is recorded in `app.md`, the app notice/provenance material, and the release SBOM.
An adapter without provenance is not reviewable.

## 5. Upstream policy

- Prefer **unmodified upstream** builds. Pin an immutable upstream revision and verify the fetched
  artifact against a publisher-provided checksum or signature when one is available.
- Firefox is distributed under MPL-2.0. Preserve Mozilla source availability/offer and trademark
  requirements; changed builds must not be presented as official Firefox.
- VLC's upstream `COPYING` identifies the application as **GPL-2.0**. Do not assume a later-version
  grant. Included libraries and modules keep their own licenses, commonly LGPL;
  provide corresponding source and relinking materials where required.
- A fork requires an ADR, a patch journal, and an explicit upstream revision. No silent submodule or
  cache edits.
- Aggregation in this collection does not relicense upstream software.

The detailed rules are in [`docs/06-licensing.md`](docs/06-licensing.md).

## 6. Version and ABI

`VERSION` is the source of truth. The shared format is `YY.SEMVER.BUILD.0.1[-dev]`:

- `YY`: last two digits of the year;
- `SEMVER`: the API/ABI major line, a single integer;
- `BUILD`: a four-digit build number in `1000..9999`;
- `0.1`: fixed minor/patch tail;
- `-dev`: development suffix, removed for a reviewed release.

Current version: `26.1.4280.0.1-dev`. A release is tagged `v26.1.4280.0.1` without the suffix.
The ABI baseline is **Windows 10 x64 22H2 build 19045**. An ABI change requires an ADR in
`spotlight-nt`; this collection follows the resulting baseline.

Platform pins record actual, observed full NT/X commit IDs. The initial observed baseline is:

- Spotlight NT: `18c0181378f270170df6fc8f5ea1b5bfeed98fe4`
- Spotlight X: `01edbdf61702deb00dd2331b056aeecf5c4932b6`

These values are checked-out HEADs observed on 2026-11-28, not proof of app
compatibility. Never invent a hash or copy a stale hash without verifying it.
Update pins in a focused change with test evidence.

## 7. Testing and status honesty

The first acceptance test must name:

- the fixed image and app/platform versions;
- the pinned NT/X commits and ABI;
- exact steps;
- expected output, exit code, and logs;
- a check that fails without the implementation or fix.

A single launch is not sufficient for `ready`. Record platform gaps as gaps; do not patch the app to
hide a missing API. Firefox and VLC remain non-runnable claims until the required X Win32, network,
GUI, and multimedia capabilities exist and the scenarios pass.

## 8. Releases and licensing

Releases may carry compliant binaries plus corresponding source and notices. They must not carry
Microsoft or proprietary DRM components. Before release:

1. validate all `app.md` files and status claims;
2. record actual NT/X pins and the ABI;
3. include upstream licenses, modifications, source locations/offers, and trademark notices;
4. generate an SBOM and SHA-256 manifest;
5. verify reproducibility and signing policy;
6. remove `-dev` only in a reviewed release change.

See [`docs/05-build-release.md`](docs/05-build-release.md). A documentation notice
is not a substitute for source that a license requires.

## 9. Roles and boundaries

| Role | Area | May touch | May not |
|---|---|---|---|
| `app-maintainer` | one `apps/<name>/` tree | its `src/`, tests, `app.md`, app notices | another app without owner review |
| `upstream` | upstream acquisition and adapters | pinned upstream metadata, adapters, patches | silently modify upstream or erase provenance |
| `qa` | scenarios and release evidence | app scenarios, test reports, manifests | product code without app-owner review |
| `release` | packaging and notices | release metadata, source bundles, SBOMs | change app behavior or licenses without review |
| `docs` | collection documentation | `docs/**`, root docs/templates | product code |
| `arch` | contracts, ADRs, gates | documentation and contract review | subsystem implementation |

App owners approve behavior changes. `arch` reviews contract, ABI, licensing, fork, and release-gate
changes. A role may not exceed its boundary merely because no one else is available.

## 10. Workflow, review, and handoff

- One topic per PR; no more than 600 lines of meaningful change unless reviewers
  approve a documented exception.
- Keep commits focused; use the project's conventional types and scopes.
- Include goal, verification, risks, and what is not done.
- Include DCO sign-off.
- Use the [PR template](.github/PULL_REQUEST_TEMPLATE.md).

When handing work to another agent or writing an issue/PR, use this exact block:

```text
STATE: done | partial | blocked
DONE: <what actually works, with evidence>
NOT DONE: <what remains and why>
NEXT: <the next concrete step>
RISKS: <what may break>
FILES: <key files>
```

Never write “everything is done” while an exit criterion is unmet.

## 11. Escalation

Stop and ask when:

- a rule in the inherited hard-prohibition sections would need to be broken;
- an ABI change or conflicting subsystem contract is required;
- upstream licensing, trademarks, source offers, or fork compatibility are unclear;
- a platform prerequisite does not exist and the proposal depends on it;
- the estimate has grown by 3× or more;
- a compiler/toolchain defect blocks progress.

## 12. Current commands

```bash
v run mk/build.vsh -- findit       # host Findit console binary
v run mk/build.vsh -- textrsx      # host nano-like Textrsx console binary
v run mk/build.vsh -- test-findit
v run mk/build.vsh -- test-textrsx
v run mk/build.vsh -- test-apps
v run mk/build.vsh -- fmt
v run mk/build.vsh -- all
```

Generated binaries stay under ignored `build/bin/`. Host console builds are
`bootstrap`/`partial` evidence only; they are not Spotlight X runtime acceptance.
