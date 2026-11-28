---
id: firefox
name: Firefox
kind: browser
status: planned
entry: firefox.exe
source: src/
license: MPL-2.0
delivery: upstream
upstream: https://github.com/mozilla-firefox/firefox
---

# Firefox

The preferred unmodified Mozilla Firefox browser for Spotlight X, not the system shell.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Package Firefox from <https://github.com/mozilla-firefox/firefox> as an upstream
application while preserving MPL-2.0, Mozilla source-availability, and trademark
requirements. The default image excludes optional third-party DRM modules,
including Widevine, and does not fetch them at runtime; protected media that
requires them is reported as unsupported.

## Non-goals

No desktop, shell, system settings, or OS-service ownership. Do not present a
changed build as official Mozilla Firefox.

## Dependencies

- Spotlight X Win32/PE execution, window/GUI, process/thread support, networking,
  DNS, TLS, and certificate validation. There is no runnable claim before these
  capabilities and the acceptance scenario pass.
- Select and record a full upstream commit SHA before the first build; moving
  branches/tags are not pins. The initial revision is intentionally unset while
  the app is planned.
- Offer the exact matching source archive with every binary package, recording
  repository URL, commit, archive SHA-256, build configuration, MPL-2.0 notice,
  and source location.
- Prefer an unmodified upstream build through X/Wine. A fallback requires an ADR,
  provenance, review, and a separate source-level patch series, and must be
  labeled patched. Never patch or rewrite a Firefox binary.

## First acceptance test

Use a fixed X test image recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, ABI `19045`, and the full
Firefox source revision; any unset value blocks the test. Launch with a clean
profile, load a controlled HTTP/HTTPS page, verify its known title and rendered
content, interact with it, open a second tab, and exit cleanly. Require exit code
`0` and logs showing process launch, DNS/TLS success, page load, and tab creation.
The scenario fails without the implementation or required X network/GUI support;
a browser launch alone is not a pass.
