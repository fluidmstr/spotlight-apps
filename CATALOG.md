# Spotlight full application and system catalog

Status: **living catalog** · Date: 2026-11-29 · Owner: `arch`

This is the full Spotlight catalog, not only the implementation queue. A row is not a runnable
claim. Status values are evidence states, not readiness percentages.

## 1. User applications

| Category | App / ID | Replaces or provides | Delivery | Owner | Status | Contract / note |
|---|---|---|---|---|---|---|
| File manager | **Findit** (`findit`) | Windows Explorer file workflows; macOS Finder-inspired navigation | Native V | apps | partial | [app.md](apps/findit/app.md); host core and console tests |
| Text editor | **Textrsx** (`textrsx`) | Notepad-class `.txt`/`.md` editing; nano-like console mode | Native V | apps | partial | [app.md](apps/textrsx/app.md); host core and console tests |
| Browser | **Firefox** (`firefox`) | Web browser | Upstream MPL-2.0 | apps | planned | [app.md](apps/firefox/app.md); unmodified upstream preferred |
| Media player | **VLC** (`vlc`) | Local audio/video playback | Upstream GPL-2.0 + component licenses | apps | planned | [app.md](apps/vlc/app.md); unmodified upstream preferred |
| Terminal | **Rsxterm** (`rsxterm`) | Windows Terminal / macOS Terminal-inspired terminal | Native V | apps | partial | [app.md](apps/rsxterm/app.md); PE bounded host core |
| Settings | **Settingsrsx** (`settingsrsx`) | Control Panel and modern Settings | Native V | apps | partial | [app.md](apps/settingsrsx/app.md); file-backed core |
| Task manager | **Taskrsx** (`taskrsx`) | Task Manager and Resource Monitor | Native V | apps | partial | [app.md](apps/taskrsx/app.md); read-only snapshots |
| Calculator | **Calcrsx** (`calcrsx`) | Calculator | Native V | apps | partial | [app.md](apps/calcrsx/app.md); safe arithmetic core |
| Screenshot | **Sniprsx** (`sniprsx`) | Snipping Tool | Native V | apps | planned | [app.md](apps/sniprsx/app.md); capture adapter pending |
| Paint | **Paintrsx** (`paintrsx`) | Simple raster editor, not full Photoshop | Native V | apps | planned | [app.md](apps/paintrsx/app.md) |
| Archive manager | **Archiver** (`archiversx`) | ZIP/archive browsing and safe extraction | Native V | apps | planned | [app.md](apps/archiversx/app.md) |
| Image viewer | **Viewrsx** (`viewrsx`) | Photos/image viewer basics | Native V | apps | planned | [app.md](apps/viewrsx/app.md) |
| Character map | **Charmaprsx** (`charmaprsx`) | Character Map and Unicode inspector | Native V | apps | partial | [app.md](apps/charmaprsx/app.md); Unicode host core |
| Registry editor | **Regeditrsx** (`regeditrsx`) | Registry Editor, read-only until hive/security gates pass | Native V | apps | planned | [app.md](apps/regeditrsx/app.md) |
| Disk diagnostics | **Diskrsx** (`diskrsx`) | Disk and volume diagnostics | Native V | apps | partial | [app.md](apps/diskrsx/app.md); read-only host core |
| Clock | **Clockrsx** (`clockrsx`) | Clock, calendar, alarms and timers | Native V | apps | partial | [app.md](apps/clockrsx/app.md); testable timer core |
| Font viewer | **Fontviewrsx** (`fontviewrsx`) | Font preview and glyph inspection | Native V | apps | planned | [app.md](apps/fontviewrsx/app.md) |
| PDF viewer | **Spotpdf** (`spotpdf`) | PDF reading and annotation basics | Native or reviewed upstream | apps | planned | No contract yet; engine/license decision required |
| Music library | **Spotmusic** (`spotmusic`) | Local music library and playback UI | Native V | apps | planned | May reuse VLC/libVLC after license review |
| Camera/scan | **Spotcapture** (`spotcapture`) | Camera and scanner capture | Native V | apps | planned | Depends on camera/scan drivers and image pipeline |
| Notes | **Spotnotes** (`spotnotes`) | Quick notes and checklists | Native V | apps | planned | Plain-text/document format decision required |
| Contacts/calendar | **Spotpeople** (`spotpeople`) | Contacts and calendar client | Native V | apps | planned | Requires sync/storage contracts |
| Maps | **Spotmaps** (`spotmaps`) | Offline/online map viewer | Native V | apps | planned | Requires map data/provider licensing |
| Mail | **Spotmail** (`spotmail`) | Mail client | Native or reviewed upstream | apps | planned | Requires mail protocols, identity and storage contracts |
| Office viewer | **Spotdocs** (`spotdocs`) | Document/spreadsheet/presentation viewer | Native or reviewed upstream | apps | planned | Format/license feasibility study first |

## 2. PE system applications

| Component | Provides | Owner | Status | Note |
|---|---|---|---|---|
| **Systemrsx** (`systemrsx`) | System, display, and service state snapshot | apps | partial | [app.md](apps/systemrsx/app.md); host/PE core |
| **Sppm** (`sppm`) | Spotlight Partition Manager | apps + PE | partial | [app.md](apps/sppm/app.md); confirmed file-image writes only |
| **Device Manager** (`devicersx`) | Read-only hardware inventory | X + NT | planned | Capability and contract pending |
| **Services Manager** (`svcrsx`) | Service status and controlled start/stop | X + NT | planned | Security/service contracts pending |
| **Event Log Viewer** (`logrsx`) | Kernel/app/service event logs | X + NT | planned | Persistent log storage pending |
| **Boot Manager** (`bootrsx`) | Boot configuration inspection | X + NT | planned | UEFI variable contract pending |
| **Recovery Manager** (`recoveryrsx`) | Recovery environment orchestration | PE | planned | Installer recovery adapter pending |
| **Network Status** (`netrsx`) | Network status and configuration | X + NT | planned | Network stack pending |

## 3. System applications and shell surfaces

| Component | Provides | Owner | Status | Note |
|---|---|---|---|---|
| **Spotlight X shell** | Start/launcher, task switching, notifications and session policy | X | not started | Separate from Findit; theme/DE API owned by X |
| **Spotlight X theme** | Windows 10 22H2 reference visual system | X + apps | planned | Clean-room recreation; no Microsoft assets shipped |
| **Spotlight Neo** | macOS 14+-inspired dock, menu bar, Spaces and Mission Control | X | planned | Independent theme/DE; no Apple assets shipped |
| **Theme service** | Token resolution, hot reload, light/dark/high-contrast | X | not started | Contract in [09-rsxterm-and-themes.md](docs/09-rsxterm-and-themes.md) |
| **Window manager/compositor** | Window lifecycle, snapping, workspaces, animations | X | not started | Stable extension API required before third-party DEs |
| **Spotlight search** | App/file/settings search and indexing | X | not started | Indexer service plus shell UI |
| **Notification center** | Notifications, Action Center-like history and focus rules | X | not started | Shared by both reference themes |
| **Quick settings** | Network, audio, display, power and accessibility controls | X | not started | Uses Settingsrsx providers |
| **Login/lock screen** | Authentication, session lock and resume | X + NT | not started | Depends on security/identity services |
| **File associations** | `.txt`/`.md` → Textrsx and other MIME/protocol handlers | X | not started | Findit consumes the service; no extension-based execution |
| **Clipboard manager** | History, formats and OSC 52 integration | X | not started | Rsxterm and GUI apps consume it |
| **Device manager** | Hardware inventory, drivers and device status | X + NT | not started | Read-only diagnostics before management writes |
| **Services manager** | System service status and controlled start/stop | X + NT | not started | Requires service/security contracts |
| **Event log viewer** | Kernel/app/service event logs | X + NT | not started | Requires persistent log storage |
| **System information** | Hardware, ABI, OS build and diagnostic report | X | not started | May share Taskrsx backend |
| **Task scheduler** | Scheduled tasks and triggers | X + NT | not started | Requires durable job store |
| **Startup manager** | Login items and startup app control | X | not started | Settingsrsx/Taskrsx surface |
| **Backup/restore** | File and system backup, restore and recovery UI | X + PE | not started | Destructive paths require journal and confirmation |
| **Update manager** | OS/app update discovery, staging and rollback | X | not started | No app store; signed update channels only |
| **Sound settings** | Output/input devices, volume and per-app audio | X + NT | not started | Audio service required |
| **Network settings** | Wi-Fi/Ethernet, DNS, VPN and firewall status | X + NT | not started | Network stack required |
| **Bluetooth manager** | Pairing and device management | X + NT | not started | Bluetooth driver/stack required |
| **Print/scan manager** | Printers, scanners, queues and capture | X + NT | not started | Driver and spooler contracts required |
| **Display settings** | Monitors, DPI, scaling, color and night light | X + NT | not started | Compositor/display service required |
| **Accessibility center** | Contrast, reduced motion, keyboard and AT options | X | not started | Shared UX gates apply |
| **Fonts settings** | Install/remove/preview fonts | X | not started | Font service and license validation required |
| **Storage settings** | Volumes, quotas, cleanup and health | X + NT | not started | Diskrsx remains read-only; writes need separate policy |
| **Security center** | Updates, firewall, permissions and audit status | X + NT | not started | Security subsystem required |
| **Power manager** | Battery, sleep, wake and power profiles | X + NT | not started | ACPI/power services required |
| **Locale/time settings** | Language, region, formats, time zone and NTP | X + NT | not started | Russian/English resources required |
| **Recovery environment** | Spotlight PE console, installer and recovery | PE | bootstrap | Host-tested; payload not launched by kernel yet |
| **Installer** | Attended/unattended disk installation and rollback | PE | bootstrap | File-backed host path works; physical disk adapter pending |

## 4. System services

| Service | Responsibility | Owner | Status | Consumers |
|---|---|---|---|---|
| `spotinit` | Session bootstrap and service launch | X | not started | Shell, login, apps |
| `spotcsr` | Window/input/console session broker | X | not started | GUI apps, Rsxterm |
| `spotconhost` | Console/terminal session host | X | not started | Rsxterm, CLI apps |
| `spotshell` | Launcher, task switching and session policy | X | not started | User session |
| `spotwm` | Window manager and workspace policy | X | not started | Shell, apps |
| `spotcomp` | Compositor, DPI, transparency and effects | X | not started | Shell, apps |
| `spottheme` | Theme tokens, packs and hot reload | X | not started | All GUI apps |
| `spotfont` | Font discovery, fallback and rasterization | X | not started | Textrsx, Rsxterm, GUI |
| `spotsearch` | Metadata index and query service | X | not started | Shell, Findit, Spotlight search |
| `spotnotify` | Notification storage and delivery | X | not started | Shell, apps |
| `spotaudio` | Audio graph, devices and per-app volume | X + NT | not started | VLC, Spotmusic, settings |
| `spotnet` | Network configuration and status | X + NT | not started | Firefox, mail, settings |
| `spotprint` | Print spooler and device broker | X + NT | not started | Apps, print manager |
| `spotstorefs` | Document/user-data storage and sync metadata | X | not started | Notes, mail, people |
| `spotupdate` | Update channel, verification and rollback | X | not started | Update manager |
| `spotbackup` | Backup journal, snapshots and restore | X + PE | not started | Backup/restore UI |
| `spotpower` | Power policy and wake events | X + NT | not started | Shell, settings |
| `spotdevice` | Device inventory and driver lifecycle | X + NT | not started | Device manager, settings |
| `spotlog` | Persistent structured event log | X + NT | not started | Event viewer, diagnostics |
| `spotsecurity` | Identity, permissions and audit | X + NT | not started | Login, security center |
| `spotlocale` | Resource loading and locale formatting | X | not started | All localized apps |

## 5. Platform-owned components outside spotlight-apps

| Component | Repository | Status | Note |
|---|---|---|---|
| Spotlight NT kernel | NT | partial | Syscall/process/memory/storage foundation |
| SPOTBOOT / SPOTLDR | NT | partial | UEFI boot and kernel handoff |
| ntdll syscall surface | X | bootstrap | 96 generated stubs; loader/heap/RTL absent |
| Win32 compatibility layer | X | not started | Required by Firefox/VLC and GUI apps |
| PE loader/process launch | NT + X | partial | Public zero-thread `SEC_IMAGE` processes work; initial-thread path next |
| Filesystem stack | NT | partial | FAT32 read/write; ext4/NTFS/btrfs planned |
| Registry/hive storage | NT | partial | In-memory registry; persistent hives absent |
| Security/ACL/identity | NT | not started | Required for login and privileged services |
| Network stack/drivers | NT + X | not started | Required for browser/mail/update services |
| Audio/video drivers | NT + X | not started | Required for VLC/Spotmusic |
| Print/scan drivers | NT + X | not started | Required for print/scan manager |
| Bluetooth stack/drivers | NT + X | not started | Required for Bluetooth manager |
| GUI/widget toolkit | X | not started | Required by native GUI apps |
| Compositor/window manager | X | not started | Required for Spotlight X/Neo |
| Application packaging format | X | not started | No app store or package manager planned |
| Theme/DE extension ABI | X | planned | Must be stable before third-party DEs |

## 6. Explicit exclusions

| Item | Decision |
|---|---|
| Microsoft Store / app store | Excluded; no centralized app store in the current plan |
| General package manager | Excluded; system updates use a separate signed channel |
| Full `explorer.exe` shell clone | Excluded; Findit is an app, not the desktop shell |
| Antivirus/system cleaner | Excluded from the initial application catalog |
| DRM storefront or protected-media service | Excluded; default image is DRM-free |
| Microsoft/Apple binaries, fonts, wallpapers and icon packs | Excluded; reference use only, clean-room recreation |
| Fake success stubs | Excluded; missing capabilities return honest errors |

## 7. Catalog maintenance rules

1. Add a row when an app/service/system surface is proposed.
2. Add an `app.md` contract before an application moves beyond `planned`.
3. Move to `bootstrap` only when source/build entry points exist.
4. Move to `partial` only with reproducible behavior evidence.
5. `ready` requires the named platform acceptance scenario, not just a host build.
6. Platform-owned components link to their owning repository instead of duplicating specs here.
7. App SemVer is recorded in `apps/<name>/VERSION` and in the contract body, not in frontmatter.
