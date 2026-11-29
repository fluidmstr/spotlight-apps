# Rsxterm and Spotlight theme architecture

Status: **PE host core partial; X terminal planned** · Date: 2026-11-29 · Owner: `arch`, `apps`, `x-gui`

This document plans Rsxterm and the customization layer shared by Spotlight X
applications and desktop environments. It is a contract and roadmap, not a claim
that the terminal, compositor, shell or themes already run.

## 1. Boundaries

| This plan owns | Another component owns |
|---|---|
| Rsxterm source, terminal parser, encoding layer, profiles and tests | Kernel process/PTY services in Spotlight NT |
| Theme-pack manifest, palettes, metrics and app-side theme consumption | Compositor, shell, panels and window manager in Spotlight X |
| Reference specifications for Spotlight X and Spotlight Neo | User session policy and system settings in Spotlight X |
| Desktop-extension manifest/API proposal | Stable extension ABI review and implementation in Spotlight X |

Rsxterm is an application, not a shell. A theme is data plus platform services,
not a fork of the window manager. Microsoft and Apple binaries, fonts,
wallpapers, icons and other copyrighted assets are not shipped.

### 1.1 Spotlight PE command profile

The PE profile is intentionally narrower than the X terminal emulator. It provides a bounded line
editor, quoted tokenization, safe built-ins, history/output limits, and structured app-launch
intents for the `sptdm` proof desktop. It does not execute arbitrary commands, create child
processes, implement a PTY, or claim VT/xterm rendering. Those remain later X/NT capability gates.
See [`10-pe-system-apps.md`](10-pe-system-apps.md) and the
[`rsxterm` contract](../apps/rsxterm/app.md).

## 2. Rsxterm architecture

```text
child process
    │ bytes + exit/resize events
    ▼
terminal core ── encoding decoder ── VT/xterm state machine
    │                                      │
    │                                      ▼
    │                              screen + scrollback model
    │                                      │
    └──────── input/key encoder ◀───────────┘
                   │
                   ▼
          Rsxterm GUI / host console
```

### 2.1 Core modules

- `core/screen.v`: cells, grapheme clusters, wide characters, cursor, scrollback,
  alternate screen and selection model.
- `core/vt.v`: incremental parser for CSI, OSC, DCS and ESC sequences. Malformed
  sequences are bounded and cannot allocate without limit.
- `core/encoding.v`: byte-to-Unicode decoder and Unicode-to-byte encoder with
  explicit replacement policy.
- `core/terminal.v`: combines parser, screen, input encoder and resize state.
- `host/`: host PTY/ConPTY adapter used for development and golden tests.
- `x/`: Spotlight X child-process and GUI adapter, added only after the platform
  contract exists.

The core has no GUI dependency and must run in host tests. A GUI launch without a
working core is not progress.

### 2.2 Encoding contract

| Encoding | Default use | Required behavior |
|---|---|---|
| UTF-8 | Spotlight X, OpenCode and modern CLIs | Strict decoding, replacement on invalid input, optional BOM detection |
| UTF-16LE | Windows-oriented tools and clipboard exchange | BOM-aware decode/encode, surrogate-pair validation |
| CP437 | DOS tools and retro CLIs | Full code-page table, no lossy fallback |
| CP850 | Western DOS tools | Full code-page table |
| CP1252 | Legacy Windows console output | Undefined-byte replacement is explicit |
| KOI8-R | Russian legacy tools | Round-trip fixture coverage |
| Shift_JIS | Japanese CLI output | Half-width/full-width and surrogate handling |
| GBK | Simplified Chinese CLI output | Byte-boundary-safe incremental decoding |
| Big5 | Traditional Chinese CLI output | Byte-boundary-safe incremental decoding |

Rules:

1. UTF-8 is the default profile and the interchange encoding inside the core.
2. The user can override encoding per profile and per session; heuristics never
   override an explicit selection silently.
3. Incremental decoders preserve partial multibyte sequences between reads.
4. Invalid sequences use U+FFFD by default and can be shown as hex diagnostics.
5. Encoding conversion is never applied to an already-decoded screen twice.

### 2.3 VT/xterm compatibility gates

P0 must cover cursor movement, erase/insert/delete, SGR 16/256/truecolor,
scroll regions, alternate screen, save/restore cursor, device status reports,
bracketed paste and basic OSC title/color/clipboard handling.

P1 adds focus events, mouse reporting, OSC 8 hyperlinks, synchronized output and
robust resize. P2 evaluates Sixel/kitty graphics and the kitty keyboard protocol.
Unsupported sequences are recorded in a coverage report and ignored safely;
they are never reported as successful rendering.

OpenCode CLI is a named compatibility target. Its acceptance scenario must
exercise UTF-8 output, alternate screen, bracketed paste, focus/mouse events,
truecolor, OSC 52 clipboard and clean exit.

## 3. Rsxterm UI and profiles

The UI is inspired by macOS Terminal: compact tab strip, profile selector,
font/color controls, translucent window option and a bottom status line for
encoding, child state and bell/activity.

A profile is data, not code:

```toml
name = "OpenCode"
encoding = "utf-8"
theme = "spotlight-neo-dark"
font_family = "Open Sans Mono"
font_size = 14
scrollback_lines = 10000
cursor_shape = "block"
bracketed_paste = true
mouse_reporting = "auto"
```

Profiles support local files, import/export and schema validation. Unknown keys
are rejected with a clear error. A broken profile falls back to the built-in
safe profile without discarding the user's file.

## 4. Theme system

### 4.1 Design tokens

Applications consume semantic tokens rather than hard-coded colors:

- `surface.background`, `surface.panel`, `surface.overlay`;
- `text.primary`, `text.secondary`, `text.disabled`;
- `accent.base`, `accent.hover`, `accent.pressed`;
- `border.default`, `focus.ring`, `selection.background`;
- `terminal.ansi0..15`, `terminal.background`, `terminal.foreground`, `terminal.cursor`;
- `metrics.window_radius`, `metrics.control_height`, `metrics.spacing`;
- `motion.duration`, `motion.reduced`.

Light, dark and high-contrast variants use the same token names. Apps must not
branch on a theme name such as `windows10` or `neo`.

### 4.2 Theme-pack layout

```text
packs/<theme-id>/
├─ manifest.toml
├─ colors.toml
├─ metrics.toml
├─ terminal.toml
├─ assets/
└─ README.md
```

The manifest records schema version, name, author, license, base theme, preview,
supported shell surfaces and asset provenance. Packs are independently licensed;
the collection license does not relicense third-party assets.

### 4.3 Runtime service in Spotlight X

The X theme service must provide:

1. Token resolution with base-theme inheritance and per-user overrides.
2. Hot reload with atomic swap and rollback on invalid data.
3. Light/dark/high-contrast switching and contrast validation.
4. Per-monitor DPI metrics and scalable icon/font selection.
5. A stable read-only API for apps and a privileged write API for Settings.
6. Auditable errors: missing token, wrong type, invalid color, unreadable asset.

Rsxterm subscribes to terminal tokens and redraws without restarting the child.
Other apps use the same service, preventing Windows-only color constants from
leaking into Findit, Textrsx or Settings.

## 5. Spotlight X theme — Windows 10 reference

The first reference theme targets **Windows 10 22H2 build 19045**. A licensed
Microsoft image may be used as a visual oracle on the development host. It is
reference-only: do not extract or redistribute Microsoft fonts, icons,
wallpapers, binaries or other assets.

Recreate the visual system with original assets and documented measurements:

- Fluent window frames, title bars, caption buttons and resize hit zones;
- taskbar/Start menu geometry, system tray, Action Center and notification style;
- light/dark surfaces, accent colors, acrylic transparency and shadow behavior;
- original icon language and color treatment, not traced Microsoft artwork;
- a metric-compatible free UI font, subject to license review, with fallback;
- focus, keyboard navigation, contrast and animation parity at 100%/125%/150% DPI.

Acceptance uses side-by-side screenshots of original reference scenes and
recreated scenes, plus functional checks for Start, search, task switching,
notifications, snap/resize and settings. Visual similarity without working
interaction is not a pass.

## 6. Spotlight Neo theme — macOS 14+ inspired

Spotlight Neo is an independent desktop environment, not an Apple asset copy.
Its reference surfaces are:

- top menu bar with app menus, status items and clock;
- Dock with magnification, running indicators, minimized windows and Trash;
- Spaces/workspaces, Mission Control and app-exposé navigation;
- multi-desktop keyboard combinations, trackpad gestures and hot corners;
- Stage Manager-style workspace grouping as an optional mode;
- translucent panels, restrained motion, rounded surfaces and centered controls.

Apple names, logos, wallpapers, sounds and fonts are not shipped. The theme uses
original Spotlight assets and free fonts. Acceptance covers workspace switching,
window movement between desktops, Dock/launchpad behavior, Mission Control and
keyboard-only operation.

## 7. Custom desktop environments

Spotlight X must not hard-code one shell. A desktop environment is a versioned
package with a manifest that declares:

- shell/panel services it provides;
- workspace and window-management policy;
- global shortcuts and hot corners;
- theme-pack dependency and fallback;
- required X extension APIs and permissions;
- accessibility and localization support.

The extension API is read-mostly and capability-scoped. A DE can implement
panels, launchers, workspace switching and policy without kernel privileges.
Unsatisfied dependencies disable the DE with a precise error and safe fallback.
Installing a DE never silently replaces the active session.

## 8. Accessibility, safety and legal gates

- All themes ship light/dark/high-contrast checks and reduced-motion behavior.
- Text contrast targets at least 4.5:1; focus is visible and keyboard reachable.
- Terminal escape handling cannot execute shell commands or access privileged APIs.
- Theme assets record author, license, source and modification status.
- No Microsoft/Apple binary, font, wallpaper, icon pack or DRM component is bundled.
- Trademarks identify compatibility targets only; no endorsement is implied.

## 9. Delivery phases

### P0 — terminal core and theme contracts

- Incremental VT parser, screen/scrollback model and encoding fixtures.
- Host PTY/ConPTY adapter and golden-stream tests.
- Theme token/manifest schemas with validator tests.
- Exit: OpenCode-like VT stream renders correctly in UTF-8/CP1252/Shift_JIS;
  invalid themes fail without partial application.

### P1 — X integration and reference shells

- Rsxterm tabs/profiles/themes and X child-process adapter.
- X theme service with hot reload and per-user overrides.
- Spotlight X and Spotlight Neo shell/theme vertical slices.
- Exit: named CLI scenario, theme switching and both desktop acceptance suites
  pass on the pinned X image.

### P2 — advanced terminal and DE ecosystem

- Splits, advanced graphics protocol evaluation, profile sync and extension API.
- Community theme/DE template and conformance suite.
- Exit: third-party theme and DE packages load without changing app code.

## 10. Immediate next steps

1. Add `apps/rsxterm/src/core/` with screen, VT and encoding unit tests.
2. Define `docs/abi/theme-manifest.md` and `docs/abi/de-manifest.md` in Spotlight X
   before implementing runtime services.
3. Create original Spotlight X/Neo preview assets only after license review.
4. Keep Rsxterm `planned` until P0 core tests pass; then move to `bootstrap`.
