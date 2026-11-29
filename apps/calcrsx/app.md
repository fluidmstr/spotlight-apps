---
id: calcrsx
name: Calculator
kind: calculator
status: partial
entry: calcrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Calculator

## Declaration

A native keyboard-first calculator for Spotlight X.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

## Purpose

Provide a keyboard-first arithmetic calculator with deterministic evaluation,
locale-aware decimal input, and clear invalid-input handling.

## Non-goals

No symbolic algebra, scripting, unit conversion, or expression execution. Do not
silently round or coerce invalid input.

## Dependencies

- Spotlight X Win32/GUI controls and keyboard focus handling.
- Shared English/Russian localization and number formatting.
- [Shared UX](../../docs/07-ux.md) error and accessibility requirements.

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.6304.0.1-dev`, the observed full NT/X/PE commit pins, and ABI `19045`;
unset pins block the test.

1. In English, use only the keyboard to evaluate `(12.5 + 7.5) * 2`; verify `40`.
2. Switch to Russian, repeat with the Russian decimal separator, and verify `40`.
3. Divide by zero; verify a specific error and no stale result.
4. Require exit code `0` and logs for each expression, locale, and error. The test
   fails if evaluation, localized input, or invalid-input handling is absent.
