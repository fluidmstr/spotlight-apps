---
id: clockrsx
name: Clock
kind: clock-calendar-timer
status: partial
entry: clockrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Clock

## Declaration

A native clock, calendar, and timer for Spotlight X.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

## Purpose

Show local and selected-zone time, a navigable calendar, and one or more timers
with explicit start, pause, cancel, and completion states.

## Non-goals

No system-time changes, automatic timezone synchronization, scheduler, or alarm
audio assets. Do not report a timer as complete before its deadline is delivered.

## Dependencies

- Spotlight X Win32/GUI controls and notification surfaces.
- Spotlight NT time/timer services and a test clock adapter.
- Locale-aware date, time, and plural resources for English and Russian.

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.6304.0.1-dev`, the observed full NT/X/PE commit pins, and ABI `19045`;
unset pins block the test.

1. With the test clock, schedule a two-second timer and advance to the deadline;
   verify exactly one completion event and the expected localized duration.
2. Start another timer, cancel before its deadline, advance past it, and verify no
   completion event.
3. Require exit code `0` and logs for scheduled time, deadline, completion count,
   cancellation, and locale. The test fails without timer services or if cancellation
   is ignored.
