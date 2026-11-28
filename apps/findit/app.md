---
id: findit
name: Findit
kind: file-manager
status: planned
entry: findit.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Findit

A Finder-inspired local file explorer for Spotlight X, not a system shell.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Provide Windows-compatible local file workflows with a macOS Finder-inspired
layout: sidebar, tabs, breadcrumb and editable path bar, list/icon views,
selection, sorting, and name search within the current folder or subtree.

Cut/copy/paste operates on paths. Cut marks a move and leaves the source until
paste succeeds. Paste never overwrites without explicit approval. Rename is
atomic within one volume and refuses invalid names or collisions. Delete names
the exact path and item count, uses a per-volume recycle area when available,
and otherwise requires a second clearly worded permanent-delete confirmation;
recursive folder deletion is stated explicitly. Properties are read-only.
Keyboard shortcuts include `Ctrl+C/X/V`, `F2`, `Delete`, `Ctrl+F`, `Ctrl+L`,
`Ctrl+T/W`, and `Alt+Left/Right`.

File associations are resolved through the shared X service: `.txt` and `.md`
open in Textrsx, while unknown types fail honestly instead of being executed by
extension alone.

## Non-goals

Not `explorer.exe` or a full shell. No desktop, taskbar, Start menu, logoff,
reboot, settings, services, device management, or OS ownership.

## Dependencies

- Spotlight X Win32/GUI, keyboard focus, clipboard, shared file dialogs, and
  accessibility behavior.
- A writable `X:` volume with directory enumeration, create/write/flush, rename,
  delete, collision, and access-error support.
- Shared file associations and child-process launch for Textrsx.
- [Shared UX](../../docs/07-ux.md) confirmation, cancellation, and honest-state
  rules.

## First acceptance test

Use a fixed X test image recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`; unset
pins block the test. Browse `X:` and open fixture `.txt` and `.md` files in
Textrsx. Under `X:\findit-fixture\`, copy, rename, and delete a fixture; verify
copied bytes, the new name, removal from the source location, collision refusal,
and the recycle/permanent-delete prompts. Close with exit code `0` and logs for
the association launch and confirmed operations. Negative collision tests must
leave existing bytes unchanged; no action may silently overwrite or remove data.
