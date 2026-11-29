# Licensing, provenance, and trademarks

Status: draft · date: 2026-11-29 · owner: `arch` and `release`
Related documents: [`../LICENSE`](../LICENSE), [`../NOTICE.md`](../NOTICE.md), [`02-app-contract.md`](02-app-contract.md), [`05-build-release.md`](05-build-release.md)

This document is a project policy summary, not legal advice. Upstream license texts control their
components. Ask for licensing review when a combination or modification is unclear.

## 1. Collection license

Project-authored Spotlight Apps documentation and native application code are
**GPL-2.0-or-later**. The complete collection license is [`LICENSE`](../LICENSE).

The collection's “or later” grant does not extend to third-party components. Aggregating Firefox, VLC,
or another independent upstream work in this collection does **not** relicense that work. Keep
upstream license notices and source obligations attached to the relevant component.

## 2. Firefox

The preferred browser is **unmodified upstream Mozilla Firefox**.

- Firefox source and official executable distributions are **MPL-2.0**.
- Mozilla trademark and branding rules are separate from MPL-2.0 and must be followed.
- Record the exact upstream repository and immutable full commit before building.
- Distribute or offer the exact corresponding source as required, and tell recipients how to obtain
  it. Record the source URL, revision, archive hash, build configuration, and MPL notice.
- Do not present a modified or patched build as official Firefox or imply Mozilla endorsement.
- Mozilla's official terms describe optional third-party content-decryption modules that may be
  downloaded. **This project's default image explicitly excludes Widevine and all proprietary DRM,
  and does not fetch those modules at runtime.** Protected media that requires them is reported as
  unsupported.

A Firefox fork requires an ADR, patch journal, upstream revision, compatibility evidence, and clear
modified-build branding. Never patch a Firefox binary.

## 3. VLC

The preferred media player is **unmodified upstream VideoLAN VLC**.

- VLC's upstream `COPYING` is **GNU GPL version 2**. Label the VLC application **`GPL-2.0`**, not
  `GPL-2.0-or-later`, unless a specific upstream file explicitly grants later versions.
- Included libraries and modules carry their own licenses, commonly LGPL. Do not relabel every
  dependency as GPL.
- Record every bundled demuxer, decoder, audio/video output, protocol handler, and plugin in the SBOM
  with version, license, source status, and enabled state.
- A GPL-2.0 binary package needs complete corresponding source or a valid written offer meeting GPL
  section 3.
- LGPL components need the source and relinking information/materials required by their licenses.
- Preserve VideoLAN/VLC copyright, license, and trademark notices. Do not imply endorsement.
- Exclude proprietary codec and DRM modules from the default image and report unsupported media
  honestly.

A VLC fork requires an ADR, patch journal, exact upstream revision, and clear modified-build
identification. Never patch a VLC binary. Do not assume the collection's GPL-2.0-or-later grant
upgrades VLC's GPL-2.0 license; keep the upstream component and its obligations distinct.

## 4. Native V apps and adapters

- Native application code is V and GPL-2.0-or-later.
- C/C++ is allowed only for unmodified upstream projects or necessary upstream adapters. Record the
  exact provenance, revision, license, reason, modifications, and build boundary.
- Project-authored adapter code defaults to GPL-2.0-or-later unless an approved license decision says
  otherwise. Linking or combining components with different licenses requires review; do not solve it
  by removing notices.
- Every dependency appears in `app.md`, app-level notices/provenance, and the release SBOM.
- Host builds currently use the unmodified V 0.5.2 standard library under its MIT license; no V
  standard-library source is vendored into this repository.

Wine or ReactOS material may be used as a source of knowledge with rewriting and attribution. Copied
code must preserve applicable license headers and notices. GPL code must not be placed under an
incompatible license.

## 5. Forks and patch journals

Unmodified upstream is the default. A fork is allowed only when the need is documented and approved.
Before merging a fork, provide:

1. an ADR stating why upstream cannot remain unmodified;
2. the exact upstream repository and full revision;
3. a patch journal listing each patch, changed files, date, rationale, author, license, and test;
4. separate `.patch` files under the app's tracked `src/` tree;
5. prominent modification notices and dates where required;
6. updated source, notices, SBOM, and acceptance evidence.

Silent edits inside an ignored `upstream/` cache are prohibited. A cache is reproducible input, not
provenance.

## 6. Binary distribution and source

A release may carry compliant binaries plus source and notices. Git still ignores generated `.exe`
files and caches.

For every binary package, the release owner must identify the applicable route and supply the required
materials:

| Component license | Required handling |
|---|---|
| GPL-2.0 / GPL-2.0-or-later | Complete corresponding machine-readable source, or a valid written offer meeting GPL section 3; include build scripts and interface definitions needed to rebuild |
| MPL-2.0 | Required covered-software source availability information and materials, exact revision, and instructions for obtaining source |
| LGPL | Corresponding library/module source and relinking information/materials required by the license |
| Other upstream terms | Follow the upstream license and notices; escalate unclear compatibility |

A source URL without the exact revision or a `NOTICE.md` without source is not sufficient by itself.
The release source manifest must connect each binary hash to its source revision and archive hash.

## 7. Hard prohibitions

Do not include:

- Microsoft `.exe/.dll/.sys/.mui`, hives, ISOs, fonts, or Microsoft PDBs;
- Windows, WRK, leaked-source, or decompiler-derived code;
- binary patches or protection circumvention;
- GPL code under an incompatible license;
- third-party code without provenance and notices;
- Widevine or other proprietary DRM in the default image;
- fabricated claims that upstream apps run before their X platform gates pass.

Public Microsoft documentation is allowed. Lawful compatibility work must be clean-room and
specification-based.

## 8. Trademarks and affiliation

Spotlight Apps is independent and is not affiliated with Microsoft, Mozilla, or VideoLAN. Firefox and
Mozilla marks belong to Mozilla Foundation; VLC and VideoLAN marks belong to their respective owners.
Use upstream names to identify source and compatibility targets only. Follow upstream branding rules
for any distributed build, and never imply endorsement or official status.

## 9. Release licensing checklist

- [ ] Collection license and every upstream license are present and accurate.
- [ ] VLC is labeled `GPL-2.0`; component LGPL/other licenses are listed separately.
- [ ] Firefox MPL-2.0 source availability and Mozilla trademark requirements are satisfied.
- [ ] No upstream “or later” grant has been invented.
- [ ] Every fork has an ADR, patch journal, and exact upstream revision.
- [ ] Every binary has corresponding source or a valid offer where required.
- [ ] LGPL relinking materials are included where required.
- [ ] Widevine/proprietary DRM is absent from the default image and is not fetched at runtime.
- [ ] SBOM, source manifest, notices, and binary hashes agree.
