# Spotlight Apps documentation

Status: draft (implementation slice) · date: 2026-11-29 · owner: `arch` and `apps-docs`
Related documents: [`../README.md`](../README.md), [`../AGENTS.md`](../AGENTS.md),
[`../NOTICE.md`](../NOTICE.md)

This directory defines the application collection's repository, contract, product, build, release,
licensing, UX, and roadmap rules. Documentation is English. Application readiness is expressed with
`planned | bootstrap | partial | ready | blocked`, never with an invented percentage.

## Current state

The repository has native host/PE-core source for Findit, Textrsx, and the first Spotlight PE
system-app slice, plus planned contracts for the remaining catalog. Host source/tests do not
establish Spotlight PE or X runtime acceptance. Firefox, VLC, and the later utility catalog remain
planned.

No Firefox or VLC compatibility claim is made before Spotlight X has the required Win32/PE, network,
GUI, and multimedia support and the application passes its reproducible acceptance scenario.

## Reading order

| Document | Use it for |
|---|---|
| [`01-repository.md`](01-repository.md) | Scope, canonical layout, ownership, version, ABI, and NT/X commit pins |
| [`02-app-contract.md`](02-app-contract.md) | Required `app.md` frontmatter, body sections, statuses, and acceptance tests |
| [`03-core-apps.md`](03-core-apps.md) | Findit, Textrsx, Firefox, and VLC product boundaries and first scenarios |
| [`04-utility-apps.md`](04-utility-apps.md) | Planned utility catalog, delivery phases, and safety boundaries |
| [`05-build-release.md`](05-build-release.md) | Source acquisition, build outputs, validation, release gates, and source bundles |
| [`06-licensing.md`](06-licensing.md) | Collection license, upstream MPL/GPL/LGPL duties, forks, notices, and trademarks |
| [`07-ux.md`](07-ux.md) | Shared navigation, keyboard, error, accessibility, and localization rules |
| [`08-roadmap.md`](08-roadmap.md) | P0/P1/P2 deliverables and platform dependency gates |
| [`09-rsxterm-and-themes.md`](09-rsxterm-and-themes.md) | Rsxterm, encoding/VT gates, theme tokens, Spotlight X/Neo and custom DE plan |
| [`10-pe-system-apps.md`](10-pe-system-apps.md) | Spotlight PE system-app profile, boundaries, and evidence ladder |
| [`adr/0001-pe-system-app-profile.md`](adr/0001-pe-system-app-profile.md) | Accepted dual X/PE app-core ownership and SemVer decision |
| [`../CATALOG.md`](../CATALOG.md) | Full app, system-app, service, platform and exclusion catalog |

## App contracts

Each application lives at `apps/<name>/app.md`. Its generated executable is
`apps/<name>/<name>.exe` and is ignored by Git. The shorthand `/.exe` means `/<name>.exe`.

Before implementation or a status advance, the owner must validate the file against
[`02-app-contract.md`](02-app-contract.md). In particular, the frontmatter keys are
`id`, `name`, `kind`, `status`, `entry`, `source`, `license`, `delivery`, and `upstream`.
Paths are app-relative: `entry` is a generated executable such as `findit.exe`,
`source` is `src/`, and `upstream` is a URL or `null`.
body includes a one-line declaration, purpose, non-goals, dependencies, and first acceptance test.

## Contribution path

1. Read [`../AGENTS.md`](../AGENTS.md), including the hard subagent limit and role boundaries.
2. Open an app proposal using
   [`.github/ISSUE_TEMPLATE/app-proposal.md`](../.github/ISSUE_TEMPLATE/app-proposal.md).
3. Review the relevant product and licensing documents.
4. Submit one focused PR with the
   [`PR template`](../.github/PULL_REQUEST_TEMPLATE.md), test evidence and DCO sign-off.

Use `v run mk/build.vsh -- validate` for contract/SemVer checks, `-- all` for registered host builds,
and `-- test-apps` for tests. Spotlight PE/X adapters and runtime acceptance remain separate work.
