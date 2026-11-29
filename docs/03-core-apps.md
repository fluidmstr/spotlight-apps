# Core applications

Status: **native host cores partial; upstream planned** · Date: 2026-11-29 · Owner: `apps`

This document defines four core Spotlight X applications. Findit and Textrsx have native host/PE-core
source and tests; Firefox and VLC remain planned upstream candidates. No PE/X runtime package or
compatibility claim is established by host evidence. P0 and P1 are delivery priorities, not
readiness percentages.

## Comparison

| Priority | Application | Purpose | Delivery | Entry | License | First acceptance |
|---|---|---|---|---|---|---|
| **P0** | [Findit](../apps/findit/app.md) | Finder-inspired local file explorer | Native | `findit.exe` | GPL-2.0-or-later | Browse `X:`, open `.txt`/`.md` in Textrsx, and safely copy, rename, and delete a fixture |
| **P0** | [Textrsx](../apps/textrsx/app.md) | Notepad-class plain-text writer | Native | `textrsx.exe` | GPL-2.0-or-later | Byte-correct create/edit/save/reopen for `.txt` and `.md` in both encodings and line-ending modes |
| **P1** | [Firefox](../apps/firefox/app.md) | Preferred upstream web browser | Upstream | `firefox.exe` | MPL-2.0 | After X Win32/network/GUI gates, launch with a clean profile and load a controlled HTTP/HTTPS page |
| **P1** | [VLC](../apps/vlc/app.md) | Preferred upstream media player | Upstream | `vlc.exe` | GPL-2.0; included libraries/modules retain their own licenses, commonly LGPL | After X Win32/multimedia gates, play an open-licensed audio/video fixture and exercise playback controls |

## Delivery order

### P0 — the local-work vertical slice

Findit and Textrsx establish the first useful application pair: browse local
storage, invoke a registered text handler, edit text, and save it back to disk.
Their contracts deliberately exclude shell and OS-management features.

1. Textrsx's text core has host-side byte-fixture tests before PE/X GUI integration; those tests
   establish host `partial` evidence, not a runnable Spotlight desktop application.
2. Findit's acceptance requires a writable `X:` volume, directory enumeration,
   launch support, and the shared `.txt`/`.md` association path to Textrsx.
3. Destructive actions require visible paths and explicit confirmation. Cut is
   not deletion; paste, rename, and delete must not silently overwrite data.

### P1 — upstream applications

Firefox and VLC follow only after the P0 slice and their platform gates. An
application being packaged, linked, or launched once is not evidence of broad
compatibility. Each needs a reproducible runtime scenario and an honest list of
unsupported features.

## Shared dependencies

| Dependency | Consumers | Required contract |
|---|---|---|
| Spotlight X Win32/PE execution | All four | Load the application, provide imports, processes, threads, synchronization, and honest errors |
| GUI, input, fonts, and window management | All four | Stable window lifecycle, keyboard/mouse input, text rendering, and usable display output |
| Local filesystem and writable volume | Findit, Textrsx | Enumerate, open, create, write, rename, delete, and flush with collision and access failures reported |
| File associations and process launch | Findit, Textrsx; useful to P1 | Resolve `.txt`/`.md` to Textrsx and launch the handler without treating an extension as executable authority |
| Network stack and TLS trust | Firefox | DNS, HTTP/HTTPS, sockets, TLS, certificates, and clear failure states |
| Multimedia subsystem | VLC | Demux/decode paths, audio and video output, timing, and device-error reporting |
| Packaging and provenance | All four | Reproducible manifest, SBOM, license notices, source offer, hashes, and pinned dependencies |

No core application owns the desktop, taskbar, Start menu, settings, services,
device management, logoff/reboot flow, or system shell.

## Upstream provenance and compatibility

Firefox uses <https://github.com/mozilla-firefox/firefox> under MPL-2.0, with
Mozilla trademark rules kept separate from the license. VLC uses
<https://code.videolan.org/videolan/vlc>; its upstream `COPYING` specifies
GNU GPL version 2 only, so the application is `GPL-2.0` with no later-version
grant assumed. Included libraries and modules retain their own licenses,
commonly LGPL.

For both upstream applications:

- A full commit SHA must be selected and recorded before the first build; the
  planned status does not pretend that a source pin already exists.
- Every binary package must offer the exact matching source archive and record
  its URL, commit, SHA-256, build configuration, and license notices.
- Prefer unmodified upstream source builds through X/Wine. A fallback requires
  an ADR-backed, reviewed source patch series and a clearly labeled patched
  build. Binary patching is prohibited.
- Firefox's default image excludes optional third-party DRM modules, including
  Widevine. VLC's default image publishes a codec/plugin inventory and excludes
  proprietary codec or DRM modules.

## Current evidence and limits

Findit and Textrsx build and test on the host, with app SemVer `0.1.0`. Their PE/X GUI adapters,
fixed-image acceptance, accessibility checks, and runtime packaging remain incomplete.

Firefox and VLC have contracts only. No upstream source revision is selected, no binary is bundled,
and no runtime claim is made:

- Firefox is not runnable before the required X Win32, network, and GUI support exists and its
  runtime scenario passes.
- VLC is not runnable before the required X Win32 and multimedia support exists and its runtime
  scenario passes.
- Neither upstream browser nor media player is a system shell; VLC is not a media center.
