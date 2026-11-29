---
id: textrsx
name: Textrsx
kind: text-editor
status: partial
entry: textrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Textrsx

A clean-room, nano-like plain-text console editor for `.txt` and `.md` on the host and future
Spotlight PE/X surfaces, not an IDE.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

## Purpose

Provide an optional-path Unicode editor with save, modified-state confirmation, line cut/paste,
search, replacement, and nano-like header/status/help lines. Ordinary saves preserve a detected
UTF-8 or UTF-16LE BOM, each existing LF/CRLF/CR terminator, mixed line endings, and the presence or
absence of a final newline. Unsupported extensions fail before any content is written.

The implementation is independently written. No GNU nano source, binaries, or other editor code is
vendored.

## Non-goals

No IDE, syntax highlighting, Markdown preview, plugins, projects, debugging, rich text, document
formatting, undo history, or windowed GUI in this bootstrap.

## Dependencies

- V 0.5.2 and its unmodified MIT-licensed standard library, including `readline`, `os`, `term`, and
  `encoding.utf8` for host console and file access.
- Host file read/write support with byte-oriented I/O.
- Future Spotlight PE freestanding file/input adapters and `sptdm` text surface; the host editor
  binary is not itself a bootable PE payload.
- Future Spotlight X Win32/GUI text rendering, Unicode fonts, keyboard focus, clipboard, shared
  Open/Save dialogs, accessibility, and `.md`/`.txt` file associations remain integration gaps.

## First acceptance test

Use app version `0.1.0`, collection version `10.0.19045.1-dev`, and V 0.5.2 on the Windows host. From the repository
root, run:

```text
v fmt -verify apps/textrsx
v test apps/textrsx/src
v -o build/bin/textrsx.exe apps/textrsx/src
```

All three commands must exit `0`; the test summary must report four passing test files. The tests
cover UTF-8 with and without BOM, BOM-marked UTF-16LE including surrogate pairs, LF/CRLF/mixed
endings, final-newline preservation, Unicode editing, cut/paste, search/replace, modified-state
confirmation, fallback commands, and unsupported-extension rejection. Removing the codec, editor,
or extension guard must fail the corresponding test. `build/` is ignored and is not a release
artifact.

The X acceptance image remains gated on the repository's observed NT/X pins and ABI `19045`; this
host test does not claim X compatibility.

## Console track

- `textrsx [file.txt|file.md]` opens an existing file or a new named document. With no path, it
  starts an unnamed UTF-8 document without BOM.
- `Ctrl+O` saves, prompting for a path when needed. `Ctrl+X` exits and asks yes/no/cancel when the
  buffer is modified. Save As currently changes the path; explicit encoding/newline conversion is
  not implemented.
- Arrow keys, Home/End, Backspace, Delete, Enter, and Tab edit by Unicode rune. `Ctrl+K` cuts the
  current line and `Ctrl+U` pastes it at a line boundary.
- `Ctrl+W` performs case-sensitive forward search with wrapping. `Ctrl+\` asks for search and
  replacement text, then replaces all matches on single lines. The fallback also provides
  `:previous TEXT`.
- `--line`, redirected stdin, or unavailable raw input selects a line-oriented fallback. Plain text
  inserts; `:set`, `:newline`, `:save`, `:saveas`, `:search`, `:replace`, and `:quit` use the same
  core editor operations. Run `textrsx --help` for the full command list.

## GUI/X integration gaps

There is no Spotlight X window, shared file dialog, file-association launch, system clipboard,
Unicode font integration, accessibility behavior, or word wrap. Save As conversion controls and
GUI next/previous search navigation are also absent. The raw console path builds on the host but
still needs interactive terminal validation across Windows Console, ConPTY, and ANSI terminals.
No fixed PE or X image has exercised this app, so status remains `partial`.
