# Spotlight application catalog

Each application links its reviewed `app.md` contract. A catalog row is not a runnable claim;
current status and evidence are recorded in the contract.

## Core applications

| Priority | App | Declaration |
|---|---|---|
| P0 | [Findit](findit/app.md) | Spotlight built-in local file explorer |
| P0 | [Textrsx](textrsx/app.md) | Spotlight built-in Notepad-class `.txt`/`.md` editor |
| P1 | [Firefox](firefox/app.md) | Preferred unmodified Mozilla Firefox upstream package |
| P1 | [VLC](vlc/app.md) | Preferred unmodified VideoLAN VLC upstream package |

## Spotlight PE system applications

| App | Declaration |
|---|---|
| [Rsxterm](rsxterm/app.md) | Bounded PE command console and app-launch intents, not a shell |
| [Systemrsx](systemrsx/app.md) | System/display/service information viewer |
| [Taskrsx](taskrsx/app.md) | Read-only process and thread snapshot viewer |
| [Sppm](sppm/app.md) | Spotlight Partition Manager for inspected/planned file images |
| [Diskrsx](diskrsx/app.md) | Read-only disk and volume diagnostics |
| [Settingsrsx](settingsrsx/app.md) | Reversible file-backed settings control panel |
| [Calcrsx](calcrsx/app.md) | Safe keyboard-first calculator |
| [Clockrsx](clockrsx/app.md) | Clock, calendar, and testable timer |
| [Charmaprsx](charmaprsx/app.md) | Unicode character and UTF-8 inspector |

## Later utility applications

| Priority | App | Declaration |
|---|---|---|
| P1 | [Sniprsx](sniprsx/app.md) | Spotlight built-in screenshot tool |
| P2 | [Paintrsx](paintrsx/app.md) | Spotlight built-in simple raster editor |
| P2 | [Archiver](archiversx/app.md) | Spotlight built-in safe archive manager |
| P2 | [Viewrsx](viewrsx/app.md) | Spotlight built-in read-only image viewer |
| P2 | [Regeditrsx](regeditrsx/app.md) | Spotlight built-in read-only registry browser |
| P2 | [Fontviewrsx](fontviewrsx/app.md) | Spotlight built-in font preview and glyph inspector |

The detailed comparison, shared dependencies, PE ownership boundary, and phased delivery plan are
in [`../docs/03-core-apps.md`](../docs/03-core-apps.md),
[`../docs/04-utility-apps.md`](../docs/04-utility-apps.md),
[`../docs/10-pe-system-apps.md`](../docs/10-pe-system-apps.md),
[`../docs/08-roadmap.md`](../docs/08-roadmap.md), and the full
[`../CATALOG.md`](../CATALOG.md).
