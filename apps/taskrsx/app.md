---
id: taskrsx
name: Task Manager
kind: process-thread-performance-viewer
status: partial
entry: taskrsx.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Task Manager

## Declaration

Taskrsx is a read-only native process and thread snapshot viewer for Spotlight X and the Spotlight PE proof desktop; it never terminates, kills, or debugs processes.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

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
`10.0.19045.1-dev`, the observed full NT/X commit pins, and ABI `19045`;
unset pins block the test.

1. Run a fixture process with a known PID and one child thread.
2. Verify that Task lists the process and thread with the correct identifiers.
3. Exit the thread and refresh; its entry must disappear.
4. Force one performance metric to be unavailable and verify the label
   “Unavailable”, not zero.
5. Require exit code `0` and logs for process, thread, refresh, and metric states.
   The test fails without enumeration or if missing data becomes zero.

## Current host evidence

`v test apps/taskrsx/src` passes ordering/filtering, missing-metric, duplicate
and invalid ID, malformed input, orphan thread, and read-only refusal tests.
`v run mk/build.vsh -- taskrsx` builds `build/bin/taskrsx.exe`. The CLI
accepts `--snapshot FILE [--json] [--process PID]`, sorts processes and threads
deterministically, renders `Unavailable` for absent metrics, and refuses
process-control commands. This is host `partial` evidence only; live Spotlight
PE process enumeration and GUI acceptance remain incomplete.

## PE/X integration gaps

- No live PE process/thread enumeration adapter is implemented; input is a JSON
  snapshot.
- No terminate, kill, suspend, debug, or memory-inspection path exists by design.
- GUI/virtualized list and runtime acceptance are absent.
