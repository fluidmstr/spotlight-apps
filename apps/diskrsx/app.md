---
id: diskrsx
name: Disk
kind: disk-volume-diagnostics
status: partial
entry: diskrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Disk

## Declaration

A native read-only disk and volume diagnostics tool for Spotlight X.

Owner: `apps` ∑ Updated: 2026-11-29 ∑ App version: `0.1.0` (SemVer)

## Purpose

Display read-only disk and volume diagnostics, including identifiers, filesystem,
capacity, free space, and supported geometry. Label every unavailable field and
open the backing volume with read-only access.

## Non-goals

No partition creation or deletion, formatting, filesystem repair writes, cleanup,
or sector writes. A diagnostic failure must not trigger a fallback write path.

## Dependencies

- Spotlight X Win32/GUI and shared error reporting.
- Spotlight NT volume, filesystem, and device-geometry query services.
- Explicit read-only handle/access policy.

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.6304.0.1-dev`, the observed full NT/X/PE commit pins, and ABI `19045`;
unset pins block the test.

1. Query a mounted FAT32 fixture volume and compare identifier, filesystem label,
   total size, and free space with the manifest.
2. Confirm partition and format commands are absent or disabled.
3. Inject a volume-query failure; verify ‚ÄúUnavailable‚Äù fields and inspect logs to
   confirm no write API call.
4. Require exit code `0` and logs for the manifest comparison and negative query.
   The test fails without read-only diagnostics or if any write path runs.
