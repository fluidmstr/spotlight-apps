---
id: archiversx
name: Archiver
kind: archive-manager
status: planned
entry: archiversx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Archiver

## Declaration

Archiver is a native safe archive manager for Spotlight X.

Owner: `apps` · Updated: 2026-11-28

## Purpose

List, create, and extract supported archives with visible entry paths, sizes, and
safe destination handling.

## Non-goals

No package installation, app store, executable-archive autorun, or in-place archive
rewrite. Never extract outside the selected destination or overwrite by default.

## Dependencies

- Spotlight X Win32/GUI and shared Findit Open/Save dialogs.
- Filesystem query/write services and a tested archive codec.
- Path normalization, traversal rejection, and collision handling defined by the
  [shared UX contract](../../docs/07-ux.md).

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`;
unset pins block the test.

1. Create an archive with nested paths and Unicode filenames, list its entries, and
   extract it into an empty directory.
2. Compare every extracted file with its source SHA-256 hash.
3. Extract a `../` traversal fixture and verify rejection; decline an overwrite and
   verify existing bytes remain unchanged.
4. Require exit code `0` and logs for entries, hashes, traversal rejection, and
   collision refusal. The test fails without archive I/O or either safety check.
