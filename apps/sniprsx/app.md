---
id: sniprsx
name: Snip
kind: screenshot-tool
status: planned
entry: sniprsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Snip

## Declaration

A native screenshot capture tool for Spotlight X.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Capture a selected screen region or window and provide the result through the
clipboard and shared Save workflow. Show capture bounds and completion only after
the pixels are available.

## Non-goals

No screen recording, remote capture, image editor, or automatic upload. Never
substitute a blank image for a failed capture.

## Dependencies

- Spotlight X desktop/window capture and clipboard contracts.
- Spotlight X PNG encoding or shared image codec.
- Findit/Open-Save navigation and the [shared UX rules](../../docs/07-ux.md).

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`;
unset pins block the test.

1. Capture a deterministic 100 by 50 pixel fixture and record the selected bounds.
2. Save the PNG and compare its dimensions and pixel checksum with the fixture;
   compare pasted clipboard pixels as well.
3. Start another capture and cancel; verify no file or clipboard change.
4. Require exit code `0` and logs for bounds, checksum, clipboard, and cancellation.
   The test fails without capture or if cancellation has side effects.
