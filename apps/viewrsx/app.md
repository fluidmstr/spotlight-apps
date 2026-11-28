---
id: viewrsx
name: Image Viewer
kind: image-viewer
status: planned
entry: viewrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Image Viewer

## Declaration

A native read-only image viewer for Spotlight X.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Open common image formats, display dimensions and decoding state, and support
keyboard zoom and navigation through the current Findit folder. Keep viewing
read-only.

## Non-goals

No raster editing, raw-camera pipeline, animation editor, or hidden format
conversion. Do not display a partial decode as a valid image without warning.

## Dependencies

- Spotlight X Win32/GUI rendering and input.
- Spotlight X image decoders and Findit folder navigation.
- [Shared UX](../../docs/07-ux.md) keyboard, localization, and error behavior.

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`;
unset pins block the test.

1. Open known PNG and JPEG fixtures and compare displayed dimensions with their
   manifest values.
2. Fit to window, zoom with the keyboard, and move to the next image in folder order.
3. Open a corrupt image; verify the decoder error and that the previous image stays
   intact.
4. Require exit code `0` and logs for formats, dimensions, navigation, and the
   negative decode. The test fails without decoding or honest error handling.
