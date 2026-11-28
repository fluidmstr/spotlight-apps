---
id: vlc
name: VLC
kind: media-player
status: planned
entry: vlc.exe
source: src/
license: GPL-2.0
delivery: upstream
upstream: https://code.videolan.org/videolan/vlc.git
---

# VLC

The preferred unmodified VideoLAN VLC media player for Spotlight X, not a media center or shell.

Owner: `apps` · Updated: 2026-11-28

## Purpose

Package VLC from <https://code.videolan.org/videolan/vlc> as an upstream
application. VLC's upstream `COPYING` specifies GNU GPL version 2 only; the
application is `GPL-2.0`, with no later-version grant assumed. Included
libraries and modules retain their own licenses, commonly LGPL. Before
packaging, publish an inventory of every bundled demuxer, decoder, audio/video
output, protocol handler, and plugin with version, license, source status, and
enabled state. Proprietary codec or DRM modules are excluded from the default
image and reported as unsupported.

## Non-goals

No media library management, media-center shell, desktop, system settings, or
OS-service ownership. Do not present a changed build as an unmodified upstream
build.

## Dependencies

- Spotlight X Win32/PE execution, window/GUI, audio output, video output, and the
  required demuxer/decoder paths. There is no runnable claim before these
  capabilities and the acceptance scenario pass.
- Select and record a full upstream commit SHA before the first build; moving
  branches/tags are not pins. The initial revision is intentionally unset while
  the app is planned.
- Offer the exact matching source archive with every binary package, recording
  repository URL, commit, archive SHA-256, build configuration, licenses, source
  location, and relinking materials where required.
- Prefer an unmodified upstream build through X/Wine. A fallback requires an ADR,
  provenance, review, and a separate source-level patch series, and must be
  labeled patched. Never patch or rewrite a VLC binary.

## First acceptance test

Use a fixed X test image recording collection/app version
`26.1.4280.0.1-dev`, the observed full NT/X commit pins, ABI `19045`, and the full
VLC source revision; any unset value blocks the test. Play a bundled
open-licensed video fixture with known duration and audio; verify visible motion,
audio output, pause, seek, volume, stop, and clean exit. Require exit code `0` and
logs identifying the fixture, selected demuxer/decoder, audio/video outputs, and
control actions. The scenario fails without the implementation or required X
multimedia support; a player launch alone is not a pass.
