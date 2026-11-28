---
id: rsxterm
name: Rsxterm
kind: terminal-emulator
status: planned
entry: rsxterm.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Rsxterm

## Declaration

Rsxterm is the Spotlight X terminal emulator: macOS Terminal-inspired, encoding-aware,
themeable, and not a shell.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Run an explicitly selected child process and render its output, input, control
sequences, resize behavior and exit state. UTF-8 is the default, with selectable
legacy and multibyte encodings for real CLI tools such as OpenCode. Profiles,
fonts, colors, opacity and key bindings are user-customizable without forking
the application.

The terminal core must support the VT/xterm subset used by modern CLIs: cursor
movement, erase/insert/delete, scroll regions, alternate screen, 16/256/truecolor
SGR, bracketed paste, focus and mouse reporting, OSC 8 links and OSC 52 clipboard.
Scrollback, selection, search, tabs and later splits are part of the terminal
surface; Rsxterm does not own the command language.

## Non-goals

Not a shell, command interpreter, desktop session, remote-access service or
package manager. Do not silently intercept control keys assigned to the child.
Do not execute terminal escape sequences as privileged operations.

## Dependencies

- Spotlight X Win32/GUI text rendering, Unicode fonts, clipboard, resize and input.
- Spotlight NT public child-process creation, handles, wait and exit-status services.
- A documented terminal key-ownership and escape-sequence contract.
- The X theme service and desktop-extension API described in
  [`../../docs/09-rsxterm-and-themes.md`](../../docs/09-rsxterm-and-themes.md).

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`; unset
pins block the test.

1. Launch a test child that prints known UTF-8, CP1252 and Shift_JIS banners, echoes
   one input line, enters alternate screen and exits with a known status.
2. Switch encoding per profile and verify exact visible Unicode output, replacement
   behavior for invalid sequences, cursor position and scrollback.
3. Resize the terminal, exercise bracketed paste and send `Ctrl+C`; verify no output
   loss and the documented child-interrupt behavior, then verify the exit status.
4. Apply two custom themes and verify palette, font, opacity and key-binding changes
   without restarting the child.
5. Require exit code `0` and logs for launch, encodings, output, input, resize,
   interrupt, theme reload and exit. The test fails without child execution,
   encoding conversion or terminal emulation.
