---
id: paintrsx
name: Paint
kind: raster-editor
status: planned
entry: paintrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Paint

## Declaration

A native simple raster editor for Spotlight X.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Provide a small native raster editor for creating, drawing, undoing, and saving
simple images. Keep the canvas model and PNG output deterministic for testing.

## Non-goals

No vector layers, advanced filters, animation, or desktop integration. Do not claim
a save succeeded before the image file is flushed.

## Dependencies

- Spotlight X pointer input, raster rendering, clipboard, and shared dialogs.
- PNG codec with explicit load/save errors.
- [Shared UX](../../docs/07-ux.md) unsaved-work and overwrite confirmation rules.

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`;
unset pins block the test.

1. Create a 64 by 64 canvas, draw a fixed stroke, undo it, and verify the original
   blank pixels return.
2. Redraw, save as PNG, reopen, and compare the recorded pixel hash.
3. Decline an overwrite and verify the original file bytes remain unchanged.
4. Require exit code `0` and logs for undo, pixel hashes, and overwrite refusal. The
   test fails without raster editing, PNG I/O, or confirmation handling.
