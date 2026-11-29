---
id: findit
name: Findit
kind: file-manager
status: partial
entry: findit.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Findit

A Finder-inspired local file explorer for Spotlight X and the Spotlight PE proof desktop,
starting with a working host console core and not a system shell.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

## Purpose

Provide Windows-compatible local file workflows with a macOS Finder-inspired
layout: sidebar, tabs, breadcrumb and editable path bar, list/icon views,
selection, sorting, and name search within the current folder or subtree.

The console-first implementation is functional on the host. Running `findit`
opens an interactive prompt where commands are entered directly: `pwd`, `ls`,
`cd`, `cp`, `mv`, `rm`, `mkdir`, `touch`, `cat`, `find`, `edit`, `help` and
`exit`. There is no `findit ls` or `findit cd` prefix in interactive mode. The
same command core supports one-shot CLI calls for scripts and tests.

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

- Host console track: V standard library, terminal input and local filesystem.
- Spotlight PE freestanding file/input adapters for the in-process desktop track; the host
  filesystem core is not itself a bootable PE payload.
- Spotlight X Win32/GUI, keyboard focus, clipboard, shared file dialogs, and
  accessibility behavior for the GUI track.
- A writable `X:` volume with directory enumeration, create/write/flush, rename,
  delete, collision, and access-error support.
- Shared file associations and child-process launch for Textrsx.
- [Shared UX](../../docs/07-ux.md) confirmation, cancellation, and honest-state
  rules.

## First acceptance test

Use a fixed X test image recording collection/app version
`10.0.19045.1-dev`, the observed full NT/X/PE commit pins, and ABI `19045`; unset
pins block the test. Browse `X:` and open fixture `.txt` and `.md` files in
Textrsx. Under `X:\findit-fixture\`, copy, rename, and delete a fixture; verify
copied bytes, the new name, removal from the source location, collision refusal,
and the recycle/permanent-delete prompts. Close with exit code `0` and logs for
the association launch and confirmed operations. Negative collision tests must
leave existing bytes unchanged; no action may silently overwrite or remove data.

## Current host evidence

`v test apps/findit/src/core` passes command parsing, navigation/listing,
byte-preserving copy, overwrite refusal, recursive copy/move collision,
mkdir/touch/cat/remove, find and text association. `v run mk/build.vsh -- findit`
builds `build/bin/findit.exe`. This is host `partial`
evidence only; the Spotlight PE desktop integration, Spotlight X GUI, and runtime acceptance
remain incomplete.
Redirected launcher tests set `FINDIT_FORCE_LINE=1`; interactive terminals keep the
raw nano-like Textrsx UI.
