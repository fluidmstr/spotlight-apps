---
id: textrsx
name: Textrsx
kind: text-editor
status: planned
entry: textrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Textrsx

A Notepad-class plain-text writer for `.txt` and `.md`, not an IDE.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Provide Open, Save, and Save As with a modified-state prompt and automatic
`.md`/`.txt` handling through the shared X file-association service.

Support UTF-8 with optional BOM and UTF-16LE with BOM. New files default to
UTF-8 without BOM; reopening preserves a detected BOM. Support CRLF and LF;
Save As may convert line endings explicitly, while an ordinary save does not
silently normalize existing bytes. Find/replace includes match count,
case-sensitive matching, and next/previous navigation. Optional word wrap and a
status bar show path, encoding, line-ending mode, modified state, and line/column.
Unsupported extensions are reported without changing content.

## Non-goals

No IDE, syntax highlighting, Markdown preview, plugins, projects, debugging,
rich text, or document formatting.

## Dependencies

- Spotlight X Win32/GUI text rendering, Unicode fonts, keyboard focus, clipboard,
  shared Open/Save dialogs, and accessibility behavior.
- File read/write/flush with byte-preserving encoding and newline handling.
- Shared `.md`/`.txt` file associations and [shared UX](../../docs/07-ux.md)
  cancellation and honest-error rules.

## First acceptance test

Use a fixed X test image recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`; unset
pins block the test. For both `.txt` and `.md`, create a Unicode fixture, edit
it, save, close, and reopen it. Exercise UTF-8 without BOM and UTF-16LE with BOM,
each with CRLF and LF. Compare every saved byte against fixed expected fixtures,
including BOM, line endings, final newline, and inserted text. Encoding or
line-ending conversion passes only when explicitly selected in Save As. The test
exits `0` only when all comparisons pass and logs each encoding/newline case; it
fails if Textrsx or byte-preserving file I/O is absent.
