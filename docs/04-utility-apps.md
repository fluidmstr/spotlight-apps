# Utility applications

Status: implementation slice · date: 2026-11-29 · owner: `apps`
Related documents: [`02-app-contract.md`](02-app-contract.md),
[`08-roadmap.md`](08-roadmap.md), [`10-pe-system-apps.md`](10-pe-system-apps.md)

Spotlight's native utility catalog. Priority describes delivery order, not readiness. Application
source is GPL-2.0-or-later and delivered natively. `upstream: null` means there is no third-party
application baseline; any future imported code must record its provenance and license.

## PE system-app slice

These apps have host/PE-core source and app SemVer `0.1.0`. Their current `app.md` status and evidence
control the claim; host behavior alone is not PE/X runtime acceptance.

| ID | Application | Scope | Phase | Contract |
|---|---|---|---|---|
| `rsxterm` | Rsxterm | Bounded PE command surface and launch intents | PE P0 | [app.md](../apps/rsxterm/app.md) |
| `systemrsx` | System Information | Validated system/service snapshot | PE P0 | [app.md](../apps/systemrsx/app.md) |
| `taskrsx` | Task Manager | Read-only process/thread snapshot | PE P0 | [app.md](../apps/taskrsx/app.md) |
| `sppm` | Partition Manager | GPT/MBR inspect, plan, confirmed file-image apply | PE P0 | [app.md](../apps/sppm/app.md) |
| `diskrsx` | Disk | Read-only disk and volume diagnostics | PE P0 | [app.md](../apps/diskrsx/app.md) |
| `settingsrsx` | Settings | File-backed reversible PE preferences | PE P0 | [app.md](../apps/settingsrsx/app.md) |
| `calcrsx` | Calculator | Safe arithmetic and locale decimals | PE P0 | [app.md](../apps/calcrsx/app.md) |
| `clockrsx` | Clock | Clock, calendar, and testable timer | PE P0 | [app.md](../apps/clockrsx/app.md) |
| `charmaprsx` | Character Map | Unicode scalar/UTF-8 inspection | PE P0 | [app.md](../apps/charmaprsx/app.md) |

## X and later utility catalog

| ID | Application | Scope | Phase | Contract |
|---|---|---|---|---|
| `sniprsx` | Snip | Screenshot capture | P1 | [app.md](../apps/sniprsx/app.md) |
| `paintrsx` | Paint | Simple raster editor | P2 | [app.md](../apps/paintrsx/app.md) |
| `archiversx` | Archiver | Archive manager | P2 | [app.md](../apps/archiversx/app.md) |
| `viewrsx` | Image Viewer | Image viewer | P2 | [app.md](../apps/viewrsx/app.md) |
| `regeditrsx` | Registry Editor | Read-only registry browser | P2 | [app.md](../apps/regeditrsx/app.md) |
| `fontviewrsx` | Font Viewer | Font preview and glyph inspection | P2 | [app.md](../apps/fontviewrsx/app.md) |

## Delivery sequence

**PE P0** establishes the useful installation/recovery slice: file/text tools, bounded command
console, system/task information, storage tools, settings, calculator, clock, and Unicode inspector.

**P1** adds X daily utilities and upstream packaging feasibility. **P2** adds media, archive,
registry, disk, clock, and font breadth after the required platform capabilities exist.

All applications use the [shared UX contract](07-ux.md) and the
[roadmap gates](08-roadmap.md). An unavailable service is an explicit error or disabled capability,
never simulated data.

## Safety boundaries

- `regeditrsx` is read-only until hive loading and security support are demonstrated.
- `diskrsx` remains read-only and never partitions, formats, or writes volumes.
- `sppm` is the only partition-writing app in this slice; it is limited to explicitly confirmed
  regular file-backed images, with a journal, GPT/MBR backup, and read-back verification.
- `archiversx` must reject unsafe paths and overwrite collisions before extraction.
- Terminal key handling belongs to `rsxterm`; global shortcuts must not steal its documented
  control sequences.
- No application may report success before the backing operation confirms it.

## Explicit exclusions

This catalog does not include an app store, package manager, antivirus, full desktop shell,
`explorer.exe` clone, or system cleaners. Findit supplies shared file navigation; these utilities do
not recreate a shell around it. Firefox and VLC packaging is a feasibility exercise, not a
package-management feature.
