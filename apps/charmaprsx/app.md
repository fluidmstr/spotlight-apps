---
id: charmaprsx
name: Character Map
kind: character-map
status: partial
entry: charmaprsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Character Map

## Declaration

A native Unicode character map for Spotlight X.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

## Purpose

Browse Unicode characters, inspect code points and names, preview glyphs, and copy
characters as Unicode text. Support direct code-point search for Latin and Cyrillic
workflows.

## Non-goals

No font editor, input-method editor, glyph designer, or font installer. Do not hide
a missing glyph behind a replacement character without indicating the gap.

## Dependencies

- Spotlight X Win32/GUI and Unicode text rendering.
- Unicode character database and installed-font enumeration.
- Clipboard support and English/Russian [UX rules](../../docs/07-ux.md).

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.6304.0.1-dev`, the observed full NT/X/PE commit pins, and ABI `19045`;
unset pins block the test.

1. Search for `U+0416`, select `Ж`, and preview it in a font containing the glyph.
2. Copy it, paste into `textrsx`, and verify the exact code point `U+0416`.
3. Select a code point absent from the preview font and verify the missing-glyph
   label.
4. Require exit code `0` and logs for search, clipboard code point, and missing
   glyph. The test fails without Unicode lookup, clipboard delivery, or gap reporting.
