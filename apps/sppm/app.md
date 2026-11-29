---
id: sppm
name: Spotlight Partition Manager
kind: partition-manager
status: partial
entry: sppm.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Spotlight Partition Manager

## Declaration

A native Spotlight Partition Manager for explicitly confirmed, regular file-backed disk images.
It is not a physical-disk partitioner, filesystem formatter, installer, or system cleaner.

Owner: `apps` · Updated: 2026-11-29 · App version: `0.1.0` (SemVer)

## Purpose

Inspect protective MBR and GPT metadata, build deterministic partition plans, and replace only
GPT metadata in a regular file image after an exact digest confirmation. Every write creates a
journal and a GPT/MBR backup before the first metadata write and verifies the result by readback.

## Non-goals

No physical or block-device access, filesystem formatting, payload copy, bootloader writes,
Secure Boot changes, partition-table restoration, or automatic repair. A mismatched or declined
confirmation leaves image bytes unchanged.

## Dependencies

- Host file-backed image access with read/write/sync and regular-file validation.
- Public GPT, protective MBR, and CRC32 specifications.
- Explicit confirmation and journal/backup evidence before destructive metadata replacement.
- [Shared UX](../../docs/07-ux.md) confirmation, cancellation, and honest-state rules.

## First acceptance test

Use app version `0.1.0`, collection version `26.1.6304.0.1-dev`, and V 0.5.2 on the Windows host.
From the repository root, run:

```text
v fmt -verify apps/sppm
v test apps/sppm/src
v -o build/bin/sppm.exe apps/sppm/src
```

All commands must exit `0`. Tests cover GPT fixture round trips, bad header/array CRCs, truncated
images, MBR-only detection, invalid plans, declined and mismatched confirmation zero-write proofs,
successful apply backup/journal/readback, and deterministic plan digests. The host build is `partial`
evidence only; no PE/X runtime acceptance is claimed.