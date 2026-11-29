---
id: systemrsx
name: Systemrsx
kind: system-information-viewer
status: partial
entry: systemrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Systemrsx

## Declaration

Systemrsx is a native system-information viewer for Spotlight X and the Spotlight PE proof desktop; it reports only observed or supplied state and never invents platform data.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

## Purpose

Display a structured `SystemSnapshot`: product, collection, and app versions;
ABI; mode; optional NT/PE commit IDs; display width, height, and pixel format;
keyboard and mouse readiness; and an explicit list of services with states.
The host CLI reads `--snapshot FILE` and optionally emits `--json`. Without a
snapshot, every platform field is reported as `Unavailable` while known versions
remain visible.

## Non-goals

Not a settings editor, service controller, driver manager, or kernel debugger.
No platform state is fabricated when a snapshot is absent. No process control or
privileged operation is exposed.

## Dependencies

- V standard library and JSON parsing.
- Host console output.
- Spotlight PE display/input/service state providers are not implemented by this
  slice; snapshots must be supplied by an external PE host or test fixture.

## First acceptance test

Use a fixed PE/X test image recording collection/app version
`10.0.19045.1-dev`, the observed full NT/X/PE commit pins, and ABI `19045`;
unset pins block the test.

1. Run `systemrsx --version`; verify `Systemrsx 0.1.0` and the collection
   version, exit code `0`.
2. Run `systemrsx` without `--snapshot`; verify known versions plus
   `Unavailable` for ABI, mode, commits, display, input, and services, exit
   code `0`.
3. Run `systemrsx --snapshot <valid>`; verify all supplied fields, sorted
   services, and exit code `0`.
4. Run `systemrsx --snapshot <valid> --json`; verify deterministic JSON with
   `Unavailable` sentinels for absent fields.
5. Run with malformed dimensions, formats, service states, or JSON; verify a
   clear error and exit code `1`.
6. The test fails without validation, honest unavailable rendering, or stable
   output.

## Current host evidence

`v test apps/systemrsx/src` passes valid snapshot, missing optional fields,
malformed input, and unavailable rendering tests. `v run mk/build.vsh --
systemrsx` builds `build/bin/systemrsx.exe`. This is host `partial` evidence
only; Spotlight PE runtime state capture and GUI acceptance remain incomplete.

## PE/X integration gaps

- No live PE display, input, or service-state adapter is implemented; snapshots
  are file input.
- No settings or service-control capability is exposed.
- GUI rendering and runtime acceptance are absent.