# ADR-0001: Spotlight PE system-app profile

Status: accepted · date: 2026-11-29 · owner: `arch`

## Context

Spotlight Apps was scoped to Spotlight X, while Spotlight PE already has an in-process `sptdm`
prototype with FindIt, RSXTerm and System surfaces. The PE proof desktop needs useful system tools
without moving shell, display-server, installer, or kernel implementation into this repository.
Host-only utilities also must not be presented as bootable PE applications.

## Decision

1. Spotlight Apps owns native application contracts, V host/PE cores, tests, provenance, and app
   SemVer for both Spotlight X and Spotlight PE consumers.
2. Spotlight PE continues to own `sptdm`, rendering, input routing, freestanding payload assembly,
   syscall adapters, installer integration, and image publication.
3. Every implemented app has `apps/<name>/VERSION` in stable `MAJOR.MINOR.PATCH` format. The root
   `VERSION` remains the collection/platform-line version.
4. The first PE system-app profile contains Findit, Textrsx, Rsxterm, Systemrsx, Taskrsx, Sppm,
   Diskrsx, Settingsrsx, Calcrsx, Clockrsx, and Charmaprsx.
5. Host tests can establish `bootstrap` or `partial`. `ready` requires the named PE or X runtime
   acceptance scenario. A host executable is not a freestanding PE payload.
6. Rsxterm exposes a bounded PE command surface and structured app-launch intents. It is not an
   arbitrary shell, PTY, or child-process service.
7. Sppm may write only an explicitly confirmed regular file-backed host image in this slice. It
   must create a journal and GPT/MBR backup before writing and verify the result. Physical disks,
   filesystem formatting, boot entries, and Secure Boot remain out of scope.
8. Missing NT/PE services are reported as unavailable. Snapshot viewers do not invent live data.

## Alternatives

- **Keep the repository X-only.** Rejected because it duplicates PE app logic or leaves the proof
  desktop without reviewable app contracts.
- **Move `sptdm` and the installer into Spotlight Apps.** Rejected because it violates repository
  ownership and couples app delivery to boot/display infrastructure.
- **Declare host utilities ready for PE.** Rejected because no PE runtime acceptance exists.
- **Implement a general shell in Rsxterm.** Rejected because process, PTY, security, and command
  ownership contracts are not ready.

## Consequences

- PE integration can consume stable app cores without importing shell or kernel code.
- App versions can evolve independently from the collection ABI line.
- Additional adapters and runtime acceptance work remain necessary before PE desktop delivery.
- Storage tools need especially strict negative tests because a false success can destroy data.

## Verification

- `v run mk/build.vsh -- validate` checks contracts, the app registry, and SemVer files.
- `v run mk/build.vsh -- test-apps` runs all host-core suites and build-tool tests.
- `v run mk/build.vsh -- all` builds every registered host application under ignored `build/bin/`.
- A later PE integration change must add a fixed image, payload/app versions, observed platform
  pins, exact launch steps, expected logs/markers, and a negative control before any `ready` claim.
