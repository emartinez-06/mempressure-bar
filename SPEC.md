# MemPressureBar Specification

This document is the behavioral and architectural spec for MemPressureBar.
It describes what the app must do, where its data comes from, and how it is packaged, so that any change can be checked against an agreed contract.

## 1. Goal

Show the current and recent macOS memory pressure at a glance, directly in the menu bar, with zero configuration and negligible resource cost.
The app must start at login and survive crashes without user intervention.

## 2. Data sources

All metrics come straight from the kernel via `sysctlbyname`; the app never shells out to other tools.

| Metric | Source | Meaning |
|---|---|---|
| Pressure percent | `kern.memorystatus_level` | Kernel-reported memory availability, 0-100. Pressure percent = `100 - value`, matching what Activity Monitor graphs. |
| Pressure level | `kern.memorystatus_vm_pressure_level` | Discrete system state: 1 = normal, 2 = warning, 4 = critical. |

Unknown or unreadable values degrade safely: availability defaults to 100 (0% pressure) and level defaults to normal.

### Sampling cadence

- A main-run-loop `Timer` samples every 2 seconds.
- A `DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical])` triggers an immediate extra sample when the kernel signals a pressure transition, so spikes appear without waiting for the next tick.
- History is a fixed ring of 30 samples (60 seconds).

## 3. UI contract

### Menu bar widget

- One `NSStatusItem` of fixed width 64pt.
- Rendered as an `NSImage` sparkline, one vertical bar per sample, newest at the right.
- Bar height is proportional to pressure percent, with a 1.5px minimum so idle systems still show a visible graph.
- Bar color is the discrete level recorded with that sample: `systemGreen` (normal), `systemYellow` (warning), `systemRed` (critical).
- A faint gray baseline anchors the graph; colors must be legible on both light and dark menu bars.
- The button tooltip reports the current percent and level name.

### Dropdown widget

Clicking the item opens an `NSMenu` containing:

1. A 240x60 `PressureGraphView` with the same history at larger scale and the current percent overlaid.
2. Disabled info rows: `Pressure: N% (Level)` and `Memory available: N%`.
3. A separator and `Quit MemPressureBar` (Cmd-Q).

### App chrome

The app is menu-bar only: activation policy `.accessory` plus `LSUIElement` in Info.plist.
It must never appear in the Dock or the Cmd-Tab switcher.

## 4. Process lifecycle

The app runs as a per-user **LaunchAgent**, not a launch daemon; daemons run outside the GUI session and cannot draw menu bar UI.

LaunchAgent contract (`com.eim.mempressure-bar`):

- `RunAtLoad = true`: starts at every login.
- `KeepAlive = { SuccessfulExit = false }`: relaunched by launchd after a crash, but a clean quit from the menu sticks until next login.
- stderr is captured to `~/Library/Logs/mempressure-bar.log`.

## 5. Packaging

- Built with Swift Package Manager (Swift 6 toolchain, language mode 5), macOS 13+; no Xcode project.
- `make install` assembles a minimal `MemPressureBar.app` bundle in `~/Applications` (binary + Info.plist), renders the LaunchAgent plist template with absolute paths, and bootstraps it via `launchctl bootstrap gui/$UID`.
- The bundle is unsigned/ad-hoc; distribution builds are zipped app bundles attached to GitHub releases.

## 6. Source layout

| File | Responsibility |
|---|---|
| `Sources/MemPressureBar/main.swift` | NSApplication bootstrap, accessory activation policy. |
| `Sources/MemPressureBar/AppDelegate.swift` | Status item, timer, pressure event source, menu wiring. |
| `Sources/MemPressureBar/MemoryPressureSampler.swift` | sysctl reads, `PressureLevel`/`PressureSample` types, level colors. |
| `Sources/MemPressureBar/PressureHistory.swift` | Fixed-capacity sample ring, oldest first. |
| `Sources/MemPressureBar/SparklineRenderer.swift` | Menu bar sparkline image rendering. |
| `Sources/MemPressureBar/PressureGraphView.swift` | Dropdown graph view. |
| `Resources/Info.plist` | Bundle identity, `LSUIElement`. |
| `Resources/com.eim.mempressure-bar.plist` | LaunchAgent template (`__PROGRAM__`, `__LOG__` placeholders). |
| `Makefile` | build / install / uninstall / restart / logs. |

## 7. Non-goals

- No preferences UI, configuration file, or persistence; behavior is fixed and simple.
- No network access of any kind.
- No swap, CPU, disk, or per-process breakdowns; this tool graphs one number well.

## 8. Verification checklist

1. `swift build -c release` completes with no warnings.
2. Running the binary shows the sparkline updating every 2 seconds; dropdown graph and stats match; Quit works.
3. `sudo memory_pressure -S -l warn` (then `-l critical`) turns new bars yellow, then red; releasing the simulation returns them to green.
4. After `make install`, `launchctl print gui/$UID/com.eim.mempressure-bar` reports `state = running` and no Dock icon appears.
5. `kill -9` of the running process results in relaunch by launchd within seconds.
6. After logout/login, the item reappears without manual action.
