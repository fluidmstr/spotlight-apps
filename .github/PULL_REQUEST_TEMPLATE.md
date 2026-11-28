## Goal

<!-- One topic and the user-visible or contract outcome. -->

## Scope

- App / directory:
- Change type: `feat | fix | refactor | perf | test | docs | build | chore | compat | wine`
- `app.md` status: `<before>` → `<after>` (or not applicable)
- Collection version / ABI affected:
- NT/X or upstream pin changes:

## App contract

<!-- For app.md changes, confirm app-relative semantics. -->

- `entry` is the app-relative generated executable such as `findit.exe`:
- `source` is `src/`:
- `upstream` is a URL or `null`:
- Required body sections present: Declaration / Purpose / Non-goals / Dependencies / First acceptance test:
- Status evidence matches the claimed state:

## How it was verified

<!-- Exact commands/scenarios, fixed image/version/ABI/pins, expected and observed logs/output/exit codes. For docs-only work, state the checks run. -->

```text
<evidence>
```

## Negative control

<!-- What fails without this change, or why a negative control is not applicable? -->

## Licensing and provenance

- Project code license:
- Upstream URL and exact revision:
- Component licenses and notices:
- Corresponding source / offer / LGPL relinking materials:
- ADR and patch journal for a fork:
- Trademark/branding handling:
- No Widevine/proprietary DRM in the default image:
- No Microsoft binaries, leaked sources, binary patches, or committed build outputs:

## Risks

<!-- Compatibility, data-loss, platform, supply-chain, and licensing risks. -->

## Not done

<!-- Remaining work and blockers. Do not write “everything is done” if an exit criterion is unmet. -->

## Handoff

```text
STATE: done | partial | blocked
DONE: <what actually works, with evidence>
NOT DONE: <what remains and why>
NEXT: <the next concrete step>
RISKS: <what may break>
FILES: <key files>
```

## Review checklist

- [ ] One topic; no more than 600 lines of meaningful change unless an exception is approved.
- [ ] Documentation, identifiers, comments, and commit message are English.
- [ ] No `.exe`, `build/`, or `upstream/` cache content is tracked.
- [ ] Tests are reproducible and do not hide missing platform APIs.
- [ ] License, provenance, notices, and status claims were reviewed.
- [ ] DCO sign-off is included.
