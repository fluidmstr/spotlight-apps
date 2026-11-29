# Spotlight PE system applications

Status: implementation slice · date: 2026-11-29 · owner: `apps` and `arch`
Related documents: [ADR-0001](adr/0001-pe-system-app-profile.md),
[application contract](02-app-contract.md), [utility catalog](04-utility-apps.md),
[`../CATALOG.md`](../CATALOG.md)

## Purpose

This profile defines the native system applications useful to a small installation/recovery
micro-OS. It provides source-first host/PE cores for the Spotlight PE proof desktop while keeping
`sptdm`, the installer, and payload publication in `spotlight-pe`.

A row is not a runtime claim. Host core evidence supports `partial`; PE desktop/image acceptance is
still required for `ready`.

## First system-app slice

| App | PE role | Host/PE-core behavior | Explicit boundary |
|---|---|---|---|
| [`findit`](../apps/findit/app.md) | File navigation and preview | Console file workflows and text association | Not the desktop or shell |
| [`textrsx`](../apps/textrsx/app.md) | Configuration/text editing | Unicode editing, safe save, search/replace | Not an IDE or registry editor |
| [`rsxterm`](../apps/rsxterm/app.md) | Bounded command surface | Quoted commands, safe built-ins, launch intents | Not a shell, PTY, or arbitrary launcher |
| [`systemrsx`](../apps/systemrsx/app.md) | System information | Validated snapshot and honest unavailable fields | No invented live PE telemetry |
| [`taskrsx`](../apps/taskrsx/app.md) | Process/thread viewer | Read-only deterministic snapshot | No kill, debug, or fabricated counters |
| [`sppm`](../apps/sppm/app.md) | Partition Manager | GPT/MBR inspect, plan, confirmed file-image apply | No physical disk, format, or boot writes |
| [`diskrsx`](../apps/diskrsx/app.md) | Disk/volume diagnostics | Read-only image inspection | No partition or repair writes |
| [`settingsrsx`](../apps/settingsrsx/app.md) | PE preferences | File-backed Apply/Cancel settings | No privileged registry or kernel settings |
| [`calcrsx`](../apps/calcrsx/app.md) | Calculator | Safe arithmetic parser and locale decimals | No scripting or expression execution |
| [`clockrsx`](../apps/clockrsx/app.md) | Clock/calendar/timer | Injected-clock timer state machine | No system-time changes |
| [`charmaprsx`](../apps/charmaprsx/app.md) | Unicode inspector | Scalar validation, UTF-8, curated names | No font/clipboard claim without adapters |

## Additional system surfaces

These are useful, but are not part of the first host-core slice. They remain `planned` until their
platform capability and contract gates pass.

| Surface | Why PE needs it | Blocking capability |
|---|---|---|
| Snip | Capture diagnostics or setup errors | Display capture, image codec, save/clipboard adapter |
| Image Viewer | Inspect install media and screenshots | PE image decode/render adapter |
| Device Manager | Read-only hardware inventory | Stable NT device inventory contract |
| Services Manager | Inspect service policy and failures | Service enumeration/control security contract |
| Event Log Viewer | Diagnose installer and boot failures | Persistent structured log storage |
| Boot Manager | Inspect boot configuration | UEFI variable and boot-entry services |
| Recovery Manager | Drive journal rollback/recovery | PE installer recovery adapter and confirmation UI |
| Network Status | Diagnose future update/install sources | NT network stack and driver |
| Font Viewer | Diagnose missing glyphs | PE font discovery/rasterization |
| Registry Viewer | Inspect future configuration | Read-only hive adapter and security policy |

Shell-owned surfaces such as Start, task switching, notifications, clipboard history, login/lock,
and the compositor are not applications in this repository.

## Safety and evidence ladder

1. **Host core:** parser/state logic, fixtures, negative tests, and CLI behavior.
2. **PE adapter:** bounded memory, no host libc assumptions, explicit NT service errors.
3. **Desktop surface:** keyboard/mouse behavior in `sptdm`, focus, cancellation, and localization.
4. **Image acceptance:** fixed PE image/version/pins, exact steps, expected markers/logs, and clean
   shutdown. Only this level can establish PE `ready`.

Destructive operations default to cancellation, name their exact target, require an explicit
confirmation token, and leave no success marker unless read-back verification passes.

## Build

```text
v run mk/build.vsh -- validate
v run mk/build.vsh -- test-apps
v run mk/build.vsh -- smoke
v run mk/build.vsh -- all
v run mk/build.vsh -- version
```

`mk/apps.txt` is the ordered host/PE-core build registry. Generated binaries stay in ignored
`build/bin/`; no executable, disk image, ISO, font, or Microsoft payload is committed.
