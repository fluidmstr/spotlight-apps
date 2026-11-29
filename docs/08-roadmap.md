# Roadmap

This roadmap uses pass/fail deliverables rather than readiness percentages. The PE system-app
slice has host/PE-core source, but PE/X runtime acceptance remains separate. Writing a contract or
passing a host test does not complete a runtime phase.

| Phase | Focus | Exit gate |
|---|---|---|
| PE P0 | Native PE system-app host cores | Contracts/SemVer validate; all host tests pass; storage negative controls leave bytes unchanged |
| PE runtime | `sptdm` surfaces and fixed-image acceptance | Named apps launch, handle input/cancel, log expected markers, and shut down cleanly on a pinned PE image |
| P0 | Shared contracts and a `textrsx`/Findit X slice | Text open/edit/save and Findit navigation pass automated and keyboard checks |
| P1 | Settings, Task Manager, Rsxterm, Calculator, Snip; Firefox/VLC packaging feasibility | Five P1 acceptance tests pass; both compatibility studies reach evidence-backed decisions |
| P2 | Media, archive, registry, disk, clock, and font tools | Every P2 first acceptance test and its safety checks pass |

## PE P0 — system-app host cores

Deliver the first installation/recovery utility slice: Findit, Textrsx, Rsxterm, Systemrsx,
Taskrsx, Sppm, Diskrsx, Settingsrsx, Calcrsx, Clockrsx, and Charmaprsx.

1. Every implemented app has a valid `app.md`, SemVer `VERSION`, build entry, and tests.
2. Snapshot viewers report unavailable data honestly and expose no fabricated live state.
3. Rsxterm remains a bounded command surface with structured launch intents, not a shell.
4. Sppm planning is zero-write; apply is limited to confirmed regular file images and creates a
   journal plus GPT/MBR backup before writing. Declined/mismatched confirmation changes no bytes.
5. Settings Cancel and invalid input preserve stored bytes; calculator and Unicode parsers reject
   malformed input; timer cancellation prevents completion.

**Exit:** `validate`, `test-apps`, `fmt`, and `all` pass. This establishes host `partial` evidence
only. PE desktop integration and fixed-image acceptance remain the next gate.

## P0 — contracts and text/file X slice

Deliver the manifest, launch, Open/Save, error, accessibility, and localization
contracts used by all applications. The catalog contains four core contracts and
thirteen planned utility contracts; the shared UX document defines their interaction
rules.

Build a thin `textrsx` and Findit slice before the P1 utilities:

1. Findit opens folders through sidebar, breadcrumb, typed path, and back/forward.
2. `textrsx` opens UTF-8 text, edits it, and saves through the shared dialog.
3. Closing with unsaved changes offers Save, Discard, and Cancel; Cancel leaves the
   document open and Discard performs no write.
4. Missing files, denied writes, and canceled saves produce distinct honest states.

**Exit:** all app manifests validate; Findit navigation works without a pointer; a UTF-8 English/Russian round
trip preserves content; unsaved-change tests perform the selected action exactly
once; injected I/O failures never display success.

## P1 — daily utilities and packaging feasibility

Implement and test, in order:

1. `settingsrsx`: reversible settings with explicit Apply/Cancel semantics.
2. `taskrsx`: process/thread snapshots and honest performance data.
3. `rsxterm`: child-process terminal emulation, encoding gates and documented key ownership.
4. `calcrsx`: keyboard arithmetic with locale-aware input and safe errors.
5. `sniprsx`: deterministic region capture and clipboard/save output.

For **Firefox and VLC**, prefer unmodified upstream packaging and produce separate
packaging feasibility reports. Pin exact artifact versions and hashes; record
architecture, PE/loader requirements, imported Win32 APIs and DLLs, GUI
requirements, network behavior, multimedia/codec needs, redistribution licensing,
and launch evidence or the precise blocking dependency. The default image excludes
Widevine and other proprietary DRM. Any fork requires an ADR and patch journal.
Each report ends with a go/no-go decision and named blockers. This work does not
create an app store or package manager and does not imply that either product runs.

**Exit:** all five first acceptance tests in the app contracts pass; each app passes
the shared keyboard, English/Russian, cancellation, and error-injection checks;
Firefox and VLC each have reviewed evidence and a decision. No third-party binary
is redistributed without its license and provenance recorded.

## P2 — media, archive, registry, disk, clock, and font tools

Deliver `paintrsx`, `archiversx`, `viewrsx`, `charmaprsx`, `regeditrsx`, `diskrsx`,
`clockrsx`, and `fontviewrsx` behind the same contracts.

- **Media:** deterministic raster editing, image viewing, screenshot/archive image
  handling where relevant, font rasterization, and missing-glyph reporting.
- **Archive:** safe listing and extraction, path-traversal rejection, collision
  handling, and verified content round trips.
- **Registry:** read-only browsing until hive loading and security are proven.
- **Disk:** read-only volume information and diagnostics; no partition or format
  operations.
- **Clock:** locale-aware calendar/time display and testable timer cancellation.

**Exit:** every P2 first acceptance test passes; archive hostile-path and overwrite
tests pass; registry and disk write commands remain absent or disabled; missing
media data produces an explicit error rather than fabricated output.

## Platform dependencies

| Dependency | Required by | Gate |
|---|---|---|
| Spotlight PE `sptdm`/input/file adapters | PE system apps; bounded surfaces, dialogs, input, filesystem | Fixed-image app launch, keyboard/mouse, cancellation, and clean shutdown are testable |
| Spotlight X Win32/GUI | X applications; dialogs, input, focus, DPI, clipboard, accessibility surfaces | Shared controls and keyboard/focus behavior are testable |
| Spotlight X network | Firefox/VLC feasibility and any future networked distribution | Artifact retrieval and failure handling are demonstrated; no store is implied |
| Spotlight X multimedia | Snip, Paint, View, Font View; VLC codec feasibility | Capture, decode, render, and clipboard contracts exist |
| Findit/file dialogs | Text and every app that opens or saves user files | Shared navigation and cancel semantics pass P0 |
| Spotlight NT process/thread/performance services | Task and Term; Firefox/VLC launch feasibility | Enumeration, child execution, metrics, and exit reporting are available |
| Spotlight NT registry and security | Settings persistence and Registry Editor | Read paths work; registry writes remain gated on hive/security support |
| Spotlight NT volume/filesystem services | Archiver, Disk, Paint, View, Font View | Query and file I/O are reliable; volume writes stay outside Disk |
| Spotlight NT timer/time services | Clock | Timer creation, cancellation, and deadline delivery are testable |

A PE or X phase may be blocked by any required row. Unsupported capabilities must be
reported as unavailable or disabled; substitutes and invented readiness numbers are
not acceptable. Dependencies are capability gates, not claims that the underlying
platform already provides them.

## Out of scope

No app store, package manager, antivirus, full desktop shell, `explorer.exe` clone,
or system cleaners. Packaging feasibility is documentation and controlled
experimentation only. Native utility work must not silently expand into shell
ownership.
