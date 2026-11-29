---
id: settingsrsx
name: Settings
kind: control-panel
status: partial
entry: settingsrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Settings

## Declaration

A native Spotlight control panel for user-visible settings, not a system cleaner.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

## Purpose

Provide the native Spotlight control panel for user-visible system and application
settings. Use explicit Apply/Cancel behavior and expose only settings backed by a
working provider.

## Non-goals

No kernel configuration, driver installation, system cleaner, app store, or package
manager. Do not write privileged state without a documented security contract.

## Dependencies

- Spotlight X Win32/GUI, shared controls, accessibility, and English/Russian resources.
- Shared settings schema and persistence provider; Spotlight NT registry access when
  registry-backed settings are enabled.
- [Shared UX](../../docs/07-ux.md) confirmation and honest-state rules.

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.6304.0.1-dev`, the observed full NT/X/PE commit pins, and ABI `19045`;
unset pins block the test.

1. Launch Settings and select one reversible test setting using only the keyboard.
2. Choose Apply, close, and reopen; the selected value must persist.
3. Repeat with Cancel; the stored value must remain unchanged.
4. Require exit code `0` and logs for both operations and the provider state. The
   test fails if Settings is absent or either path writes incorrectly.
