---
id: taskrsx
name: Task Manager
kind: process-thread-performance-viewer
status: planned
entry: taskrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Task Manager

## Declaration

A native process, thread, and performance viewer for Spotlight X.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Display native process and thread snapshots plus available performance counters.
Keep process identity, thread identity, timestamps, and metric provenance clear.

## Non-goals

Not a kernel debugger, service installer, or unrestricted process-termination tool.
Do not invent missing counters or present stale samples as live data.

## Dependencies

- Spotlight X Win32/GUI and virtualized list controls.
- Spotlight NT process/thread enumeration, timing, and performance-counter contracts.
- Shared error and accessibility behavior from the [UX contract](../../docs/07-ux.md).

## First acceptance test

Use a fixed X test image and X platform version, recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, and ABI `19045`;
unset pins block the test.

1. Run a fixture process with a known PID and one child thread.
2. Verify that Task lists the process and thread with the correct identifiers.
3. Exit the thread and refresh; its entry must disappear.
4. Force one performance metric to be unavailable and verify the label
   “Unavailable”, not zero.
5. Require exit code `0` and logs for process, thread, refresh, and metric states.
   The test fails without enumeration or if missing data becomes zero.
