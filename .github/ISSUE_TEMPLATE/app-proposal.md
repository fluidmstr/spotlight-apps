---
name: App proposal
about: Propose a native or upstream Spotlight Apps application with a measurable acceptance test
title: "app: <name>"
---

## Summary

<!-- One paragraph: user outcome, why this app belongs in the collection, and its boundary. -->

## One-line declaration

<!-- One sentence stating what the app is and what it is not. -->

## Proposed contract

```yaml
id: <name>
name: <Display Name>
kind: <descriptive-category>
status: planned
entry: <name>.exe
source: src/
license: <SPDX-expression>
delivery: <native|upstream>
upstream: <upstream-url-or-null>
```

Paths are app-relative. `/.exe` is shorthand for `/<name>.exe`, not a literal filename.
Implemented apps also propose `apps/<name>/VERSION` as SemVer `MAJOR.MINOR.PATCH` (initially `0.1.0`).

## Purpose

<!-- Primary workflow and expected user outcome. -->

## Non-goals

<!-- Explicit exclusions: shell, kernel, OS services, IDE, app store, proprietary DRM, etc. -->

## Dependencies and platform gates

<!-- Name required PE/X/NT capabilities, libraries, services, data, and whether each exists. Do not assume a gate is implemented. -->

- Target runtime (`host-core | Spotlight PE | Spotlight X`):
- Spotlight PE capability:
- Spotlight X capability:
- Spotlight NT capability:
- Third-party libraries/modules and licenses:
- Upstream URL and proposed immutable revision (or why it is not selected yet):
- Filesystem/network/GUI/multimedia requirements:

## First acceptance test

<!-- Fixed target image, app SemVer, collection version, ABI, applicable NT/X/PE pins, fixtures, exact steps, expected bytes/UI/output/logs/exit code, and negative control. -->

1. Setup:
2. Steps:
3. Expected result:
4. Expected logs/exit code:
5. Negative control:

## Licensing and provenance

<!-- Native: V/GPL-2.0-or-later. Upstream: exact license, notices, source offer, trademarks, component licenses. VLC application is GPL-2.0; Firefox is MPL-2.0 with separate Mozilla trademark rules. -->

- Source license:
- Corresponding source / source offer plan:
- Third-party component licenses:
- Trademark or branding constraints:
- ADR/patch journal needed for a fork? Why?
- C/C++ upstream/adapters and provenance, if any:

## DRM and safety

- Default image excludes Widevine and other proprietary DRM: yes / no / not applicable
- Proprietary codec/DRM modules excluded or reported unsupported:
- Destructive operations and confirmation/cancel behavior:
- Prohibited Microsoft/leaked/binary-patched content absent:

## Owner and readiness

- Proposed owner:
- Priority (P0/P1/P2), not a readiness claim:
- Known blockers and next concrete step:

## Checklist

- [ ] I read `AGENTS.md`, `docs/02-app-contract.md`, and `docs/06-licensing.md`.
- [ ] The proposal has one measurable first acceptance test.
- [ ] Platform dependencies are named as gates, not assumed capabilities.
- [ ] The proposal does not claim the app runs today.
- [ ] No Microsoft binaries, leaked sources, build outputs, or proprietary DRM are proposed for Git.
