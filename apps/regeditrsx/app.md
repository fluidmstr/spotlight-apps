---
id: regeditrsx
name: Registry Editor
kind: registry-browser
status: planned
entry: regeditrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Registry Editor

## Declaration

A native read-only registry browser until hive and security support exist.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Browse registry hives, keys, and values with accurate names, types, and data. The
editor is read-only until hive loading and security support are demonstrated.

## Non-goals

No create, rename, delete, import, export-to-write, or permission editing in the
initial release. Do not expose an editable control that can bypass the read-only
gate.

## Dependencies

- Spotlight X Win32/GUI tree/list controls.
- Spotlight NT registry enumeration, value decoding, and access checks.
- Hive/security support before any future write phase.

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`;
unset pins block the test.

1. Open a seeded hive and enumerate a fixture key containing `REG_DWORD` and
   `REG_SZ` values.
2. Verify names, types, and data after refresh.
3. Confirm create, rename, delete, import, and permission controls are absent or
   disabled, including through a command-line path.
4. Require exit code `0` and logs for the key, values, refresh, and disabled commands.
   The test fails without read-only enumeration or if a write path is reachable.
