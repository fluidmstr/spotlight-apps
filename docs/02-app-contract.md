# Application contract (`app.md`)

Status: draft · date: 2026-11-29 · owner: `arch` and app maintainers
Related documents: [`01-repository.md`](01-repository.md), [`03-core-apps.md`](03-core-apps.md), [`04-utility-apps.md`](04-utility-apps.md), [`06-licensing.md`](06-licensing.md), [`10-pe-system-apps.md`](10-pe-system-apps.md)

## 1. Location and identity

Every app has exactly one contract at `apps/<name>/app.md`.

- `<name>` is a lowercase ASCII slug and equals `id`.
- The generated executable is `apps/<name>/<name>.exe`.
- The shorthand `/.exe` means `/<name>.exe`. Normalize it to the concrete app name.
- `entry` is app-relative, such as `findit.exe`; it names the generated executable.
- `source` is app-relative `src/`.
- `upstream` is an upstream URL or `null`.
- Generated executables, build output, and upstream caches are not tracked.
- Implemented apps also have an app-relative `VERSION` containing stable SemVer
  `MAJOR.MINOR.PATCH`; record it in the body without changing the frontmatter schema.

The exact upstream revision, when selected, is recorded in the app's source lock/provenance material
under `src/`; a moving branch is not a revision.

## 2. Required frontmatter

All nine keys are required. Do not add an alternate schema silently; a schema change requires an ADR
and a migration of every affected `app.md`.

| Key | Required meaning |
|---|---|
| `id` | Lowercase app slug; must equal the directory name |
| `name` | Human-readable display name |
| `kind` | Descriptive app category slug, such as `file-manager`, `editor`, `browser`, `media-player`, or `control-panel`; not a status or delivery track |
| `status` | Exactly one of `planned`, `bootstrap`, `partial`, `ready`, `blocked` |
| `entry` | App-relative generated executable, such as `findit.exe` |
| `source` | App-relative `src/` |
| `license` | SPDX identifier/expression for the primary app license: native project code or the upstream application; component licenses remain in notices/SBOM |
| `delivery` | Exactly `native` or `upstream` |
| `upstream` | Upstream URL for an upstream app, or `null` for a native app |

A planned upstream app has no selected revision yet. No upstream build is allowed until an immutable,
verified full commit is recorded in its source lock/provenance material.

### Native example

```yaml
---
id: findit
name: Findit
kind: file-manager
status: planned
entry: findit.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Findit

## Declaration

Findit is a local Finder-inspired file explorer with Windows-compatible file workflows.

## Purpose

Browse local volumes, open files through the shared association service, and perform safe file
operations.

## Non-goals

No desktop, taskbar, Start menu, `explorer.exe` clone, or system shell.

## Dependencies

- Spotlight X Win32/PE execution, GUI, input, and fonts.
- Writable volume, directory enumeration, file I/O, and file associations.
- Textrsx for `.txt` and `.md` handling.

## First acceptance test

On a fixed writable `X:` image, browse a fixture tree, open `.txt` and `.md` files in Textrsx, and
copy, rename, and delete a fixture. Verify bytes, names, collision refusal, confirmations, and logs.
```

### Upstream example

```yaml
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

## Declaration

Firefox is the preferred unmodified upstream MPL-2.0 browser for Spotlight X.

## Purpose

Provide web browsing after the required X execution, GUI, and network gates pass.

## Non-goals

No OS shell, desktop, or system settings ownership. The default image excludes Widevine and
proprietary DRM.

## Dependencies

- Spotlight X Win32/PE execution, processes, threads, GUI, and input.
- DNS, sockets, HTTP/HTTPS, TLS, and certificate validation.
- Exact upstream revision, source archive, MPL notices, and Mozilla trademark terms.

## First acceptance test

On a fixed X image, launch with a clean profile, load a controlled HTTP/HTTPS page, render and interact
with it, open a tab, and exit cleanly. Record expected and observed output, logs, and exit code.
```

## 3. Required body sections

The body must contain these sections in this order:

1. **Declaration** — the first body paragraph (optionally under a `## Declaration` heading), one
   sentence stating what the app is and its boundary.
2. **Purpose** — the user outcome and primary workflow.
3. **Non-goals** — explicit exclusions, especially shell, kernel, and OS-service ownership.
4. **Dependencies** — platform capabilities, libraries, data, services, source pins, and licenses.
5. **First acceptance test** — a reproducible pass/fail scenario.

A `Role` or `Scope` section may add detail after the required sections, but it does not replace them.

### First acceptance test format

Every first acceptance test names:

- fixed app SemVer, collection version, target PE or X image/version, ABI, and applicable
  NT/X/PE commit pins;
- exact fixtures and setup;
- numbered steps;
- expected UI/file/byte/output behavior;
- expected logs and exit code;
- failure and cancellation behavior where relevant;
- a negative control or explanation of what fails without the implementation.

“It launches” or “works on my machine” is not an acceptance test.

## 4. Status lifecycle

| Status | Meaning | Exit requirement |
|---|---|---|
| `planned` | Contract and intent only; no implementation claim | Owner, source/license decision, dependencies, and first test are reviewable |
| `bootstrap` | Source skeleton or pinned upstream acquisition has started | Build entry point and provenance exist; known gaps are explicit |
| `partial` | Some reproducible behavior passes, but required behavior is missing | Evidence lists passes, failures, and unsupported APIs; no false success |
| `ready` | Required acceptance scenarios pass on the named PE or X platform baseline | Tests, source, notices, and release metadata are complete |
| `blocked` | A named external capability or decision prevents progress | Blocker, owner, issue/ADR, and next unblock action are recorded |

Statuses describe evidence, not priority. P0/P1/P2 in the roadmap are delivery order only. Never advance
a status because a document was written, a binary was downloaded, or an app started once.

## 5. Native and upstream rules

- Native application code is V and GPL-2.0-or-later.
- C/C++ is allowed only in upstream projects or necessary upstream adapters with exact provenance,
  license, purpose, and build boundary.
- Prefer unmodified Firefox and VLC upstream builds. Do not rewrite them in V and call them upstream.
- Firefox is MPL-2.0 with separate Mozilla trademark rules. VLC's application is GPL-2.0; included
  libraries/modules keep their own licenses, commonly LGPL.
- A fork requires an ADR, patch journal, and exact upstream revision.
- No Microsoft binaries, leaked sources, decompiler-derived code, or binary patching.
- Aggregation does not relicense upstream components.

See [`06-licensing.md`](06-licensing.md).

## 6. Validation checklist

Before review or a status change:

- [ ] Path, directory, `id`, and `entry` agree; `entry` is app-relative `<name>.exe`.
- [ ] Implemented app `VERSION` is valid SemVer and matches the version recorded in `app.md`.
- [ ] `source` is app-relative `src/`; `upstream` is a URL or `null`.
- [ ] All nine frontmatter keys exist and values use the documented vocabulary.
- [ ] A one-line declaration appears first, followed by Purpose, Non-goals, Dependencies, and First
      acceptance test.
- [ ] Platform dependencies are capability gates, not claims that X/NT already implements them.
- [ ] The first test is reproducible and includes expected results and negative evidence.
- [ ] License, source, upstream revision, notices, and provenance are complete for the status.
- [ ] No executable, build cache, upstream cache, proprietary DRM, or prohibited Microsoft payload is
      tracked.
