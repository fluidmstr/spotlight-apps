---
id: termrsx
name: Terminal
kind: terminal-emulator
status: planned
entry: termrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Terminal

## Declaration

A native terminal emulator for Spotlight X, not a shell.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Provide a terminal emulator that runs an explicitly selected child process and
renders its input, output, control sequences, and exit state. Term is the terminal
surface, not the command language.

## Non-goals

Not a shell, command interpreter, desktop session, or remote-access service. Do not
silently intercept control keys that the terminal contract assigns to the child.

## Dependencies

- Spotlight X Win32/GUI text rendering, Unicode fonts, clipboard, resize, and input.
- Spotlight NT public child-process creation, handle, wait, and exit-status services.
- A documented terminal key-ownership and escape-sequence subset.

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`;
unset pins block the test.

1. Launch a test child that prints a known Unicode banner, echoes one input line,
   and exits with a known status.
2. Verify exact visible output and input delivery.
3. Resize the terminal and send `Ctrl+C`; verify no output loss and the documented
   child-interrupt behavior, then verify the displayed exit status.
4. Require exit code `0` and logs for launch, output, input, resize, interrupt, and
   exit. The test fails without child execution or terminal emulation.
