---
id: rsxterm
name: Rsxterm
kind: command-console
status: partial
entry: rsxterm.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Rsxterm

## Declaration

Rsxterm is a bounded, line-oriented Spotlight PE command console core and host CLI; it is not a POSIX shell, PTY, arbitrary process launcher, or terminal emulator.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

## Purpose

Provide a small, deterministic command surface for the Spotlight PE proof desktop:
quoted tokenization, bounded input/history/output, built-in commands, and
structured launch intents that are returned to the host instead of executed.
The host CLI supports `--command TEXT`, standard input, and interactive use.

Built-in commands are `help`, `ver`, `status`, `dir [PATH]`, `clear`, and
`exit`. `launch APP` accepts only `findit`, `textrsx`, `systemrsx`, `taskrsx`,
`settingsrsx`, `calcrsx`, `clockrsx`, `charmaprsx`, `sppm`, and `diskrsx`, and
prints a JSON launch intent. Missing platform data is reported as
`Unavailable`.

## Non-goals

Not a shell, command interpreter with scripting, PTY, arbitrary process
launcher, terminal emulator, or VT emulator. No child process is executed by
Rsxterm. No Microsoft or leaked terminal implementation is used.

## Dependencies

- V standard library and host console I/O.
- Spotlight PE display/input integration is not implemented by this slice; the
  console core is UI-neutral and can be embedded by a PE host.
- Spotlight X/PE process launch remains an external capability; launch requests
  are intents only.

## First acceptance test

Use a fixed PE/X test image recording collection/app version
`10.0.19045.1-dev`, the observed full NT/X/PE commit pins, and ABI `19045`;
unset pins block the test.

1. Run `rsxterm --version` and verify `Rsxterm 0.1.0` and the collection
   version, exit code `0`.
2. Run `rsxterm --command 'help'`; verify the command list and exit code `0`.
3. Run `rsxterm --command 'launch findit'`; verify a JSON launch intent with
   `kind: launch` and `app: findit`, exit code `0`.
4. Run `rsxterm --command 'launch unknown'`; verify failure, no intent, and
   exit code `1`.
5. Run a quoted `dir` command against a fixture directory; verify sorted
   entries and exit code `0`.
6. Feed overlong or malformed input; verify a clear error and non-zero exit
   code.
7. The test fails without quoted tokenization, bounded history/output, honest
   unavailable state, or launch-intent policy.

## Current host evidence

`v test apps/rsxterm/src` passes quote, history, built-in, unknown-command,
launch-intent, directory, output-bound, and line-reader tests. `v run
mk/build.vsh -- rsxterm` builds `build/bin/rsxterm.exe`. This is host
`partial` evidence only; Spotlight PE desktop integration, input routing, and
runtime acceptance remain incomplete.

## PE/X integration gaps

- No PE display server, window, or input routing is implemented by this app.
- Launch intents are returned/printed only; execution depends on a future PE host.
- PTY, process creation, and terminal emulation are intentionally unavailable.
