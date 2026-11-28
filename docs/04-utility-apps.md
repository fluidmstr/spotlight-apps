# Utility applications

Spotlight's native utility catalog. Every application in this catalog is **planned**;
priority describes delivery order, not readiness. Application source is GPL-2.0-or-later
and delivered natively. `upstream: null` means there is no third-party application
baseline; any future imported code must record its provenance and license.

| ID | Application | Scope | Phase | Contract |
|---|---|---|---|---|
| `settingsrsx` | Settings | Control panel | P1 | [app.md](../apps/settingsrsx/app.md) |
| `taskrsx` | Task Manager | Process, thread, and performance viewer | P1 | [app.md](../apps/taskrsx/app.md) |
| `rsxterm` | Rsxterm | Encoding-aware macOS Terminal-inspired terminal emulator, not a shell | P1 | [app.md](../apps/rsxterm/app.md) |
| `calcrsx` | Calculator | Calculator | P1 | [app.md](../apps/calcrsx/app.md) |
| `sniprsx` | Snip | Screenshot capture | P1 | [app.md](../apps/sniprsx/app.md) |
| `paintrsx` | Paint | Simple raster editor | P2 | [app.md](../apps/paintrsx/app.md) |
| `archiversx` | Archiver | Archive manager | P2 | [app.md](../apps/archiversx/app.md) |
| `viewrsx` | Image Viewer | Image viewer | P2 | [app.md](../apps/viewrsx/app.md) |
| `charmaprsx` | Character Map | Unicode character map | P2 | [app.md](../apps/charmaprsx/app.md) |
| `regeditrsx` | Registry Editor | Registry browser | P2 | [app.md](../apps/regeditrsx/app.md) |
| `diskrsx` | Disk | Disk and volume diagnostics | P2 | [app.md](../apps/diskrsx/app.md) |
| `clockrsx` | Clock | Clock, calendar, and timer | P2 | [app.md](../apps/clockrsx/app.md) |
| `fontviewrsx` | Font Viewer | Font viewer | P2 | [app.md](../apps/fontviewrsx/app.md) |

## Delivery sequence

**P1** establishes the useful daily slice: Settings, Task Manager, Rsxterm,
Calculator, and Snip. Each application has one measurable first acceptance test in
its `app.md`.

**P2** adds media and productivity breadth: Paint, Archiver, Image Viewer, Character
Map, Registry Editor, Disk, Clock, and Font Viewer. Media work includes image decoding
and rendering; archive work must be safe before extraction is enabled.

All applications use the [shared UX contract](07-ux.md) and the
[roadmap gates](08-roadmap.md). Platform capabilities come from Spotlight X
(Win32/GUI, network, and multimedia contracts) and Spotlight NT (process, registry,
volume, timer, and security services). An unavailable service is an explicit error
or disabled capability, never simulated data.

## Safety boundaries

- `regeditrsx` is read-only until hive loading and security support are demonstrated.
- `diskrsx` remains read-only and never partitions, formats, or writes volumes.
- `archiversx` must reject unsafe paths and overwrite collisions before extraction.
- Terminal key handling belongs to `rsxterm`; global shortcuts must not steal its
  documented control sequences.
- No application may report success before the backing operation confirms it.

## Explicit exclusions

This catalog does **not** include an app store, package manager, antivirus, full
desktop shell, `explorer.exe` clone, or system cleaners. Findit supplies shared file
navigation; these utilities do not recreate a shell around it. Firefox and VLC
packaging is a P1 feasibility exercise, not a package-management feature.
