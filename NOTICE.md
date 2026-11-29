# NOTICE — Spotlight Apps

Status: draft · date: 2026-11-29 · owner: `release` and `arch`
Related documents: [`LICENSE](LICENSE), [`README.md`](README.md), [`docs/06-licensing.md`](docs/06-licensing.md), [`docs/05-build-release.md`](docs/05-build-release.md)

## Project license

The Spotlight Apps collection's own documentation and project-native code are licensed under the
**GNU General Public License, version 2 or (at your option) any later version**
(**GPL-2.0-or-later**). The complete license text is in [`LICENSE`](LICENSE).

This license applies to project-authored material. It does not relicense separately distributed
upstream components merely because they are aggregated in this collection.

## Current contents

As of `10.0.19045.1-dev`, this repository contains project-authored V host/PE-core sources for
Findit, Textrsx, and the first Spotlight PE system-app slice, plus documentation and metadata.
It does **not** bundle Firefox, VLC, Microsoft binaries, proprietary DRM, or other third-party
executables. Host builds use the unmodified MIT-licensed V standard library; generated binaries
remain ignored and are not release assets in this repository.

There is therefore no third-party binary source offer in this repository at this time. Future releases
that distribute binaries must add the applicable notices and source materials before publication.

## Upstream components planned for review

| Component | Upstream license | Required release notice and source handling |
|---|---|---|
| Firefox | MPL-2.0 | Preserve upstream notices; record the exact source revision and Mozilla source availability/offer; follow Mozilla trademark rules. Mozilla's official terms describe optional third-party content-decryption modules, but this project's default image explicitly excludes Widevine and proprietary DRM and does not fetch them at runtime. A modified build must not be presented as official Firefox. |
| VLC | GPL-2.0 application; included libraries/modules retain their own licenses, commonly LGPL | Preserve upstream notices; provide corresponding source for GPL components and source/relinking materials for LGPL components where required. Do not assume a later-version grant for the VLC application. |

The default image excludes Widevine and other proprietary DRM. Upstream app and library licenses are
listed component by component in the release SBOM and source notices.

## Forks and modifications

Preferred upstream delivery is unmodified. A fork requires an ADR, a patch journal, and an exact
upstream revision. Modified files must carry prominent change notices and dates where their licenses
require them. Do not remove upstream copyright, license, or trademark notices.

## Source and release obligations

For every future binary release, the release owner must verify that:

- GPL binaries are accompanied by complete corresponding source or a valid written offer satisfying
  the license;
- MPL covered software is accompanied by the required source availability information and materials;
- LGPL components include the source and relinking information/materials required by their license;
- build scripts and interface definitions needed to rebuild covered binaries are included;
- all third-party notices, modifications, and trademark statements are present.

This `NOTICE.md` is a summary, not a replacement for upstream license texts or a substitute for
required source distribution.

## Trademarks and affiliation

Spotlight Apps is an independent project and is not affiliated with Microsoft, Mozilla, or VideoLAN.
Firefox is a trademark of Mozilla Foundation in the United States and other jurisdictions. VLC and
VideoLAN names and marks belong to their respective owners. Upstream names are used only to identify
source and compatibility targets; no endorsement is implied.

## Target

- Collection version: `10.0.19045.1-dev`
- First native app SemVer line: `0.1.0`
- ABI target: Windows 10 x64 22H2 build 19045
- Spotlight NT commit pin: `84bd91e7f38c8992bc8904702817a81678b68751`
- Spotlight X commit pin: `52218041e087d0b2604e319bfcb0ae15304d6398`
- Spotlight PE commit pin: `d894fae968ed8ab0beae33734d041947871c0521`

Pins are observed `origin/main` commits verified on 2026-11-29, not proof of application
compatibility. Future pin
changes must use actual, verified commit IDs in the platform pin registry described in
[`docs/01-repository.md`](docs/01-repository.md).
