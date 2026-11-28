---
id: fontviewrsx
name: Font Viewer
kind: font-viewer
status: planned
entry: fontviewrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Font Viewer

## Declaration

A native installed-font viewer for Spotlight X.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Enumerate and preview installed font files, show family/style metadata, and render
sample text at selectable sizes. Report missing glyphs and unsupported font data
explicitly.

## Non-goals

No font installation, removal, editing, licensing manager, or automatic webfont
download. Do not substitute missing glyphs without identifying them.

## Dependencies

- Spotlight X font enumeration and rasterization contracts.
- Spotlight X Win32/GUI text rendering and shared Open workflow.
- Font metadata parsers and English/Russian [UX rules](../../docs/07-ux.md).

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`;
unset pins block the test.

1. Open a fixture font containing Latin and Cyrillic glyphs and verify family and
   style metadata.
2. Render the sample at two sizes and compare the expected distinct raster bounds.
3. Render a code point absent from the font and verify the missing-glyph label.
4. Require exit code `0` and logs for metadata, sizes, bounds, and the negative glyph.
   The test fails without font parsing/rendering or gap reporting.
