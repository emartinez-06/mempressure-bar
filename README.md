# MemPressureBar

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue)
![Swift](https://img.shields.io/badge/swift-6.0-orange)
![License](https://img.shields.io/badge/license-MIT-green)

A tiny, dependency-free macOS menu bar app that shows a live memory pressure sparkline.
Each bar covers one 2-second sample of the last 60 seconds, colored by the system's pressure level at that moment: green (normal), yellow (warning), red (critical).

## Widgets

**Menu bar sparkline** (64pt wide, always visible):

![Menu bar sparkline](assets/menubar-sparkline.png)

**Dropdown graph** (click the menu bar item):

![Dropdown graph](assets/dropdown-graph.png)

The dropdown also shows the current pressure percent, the discrete pressure level, available memory, and a Quit item.

## How it works

Pressure is read directly from the kernel via `sysctlbyname`, with no shelling out and no polling of other processes.
`kern.memorystatus_level` provides the continuous 0-100 availability metric (pressure = 100 minus that), which is essentially the number Activity Monitor graphs.
`kern.memorystatus_vm_pressure_level` provides the discrete normal/warning/critical level used for coloring.
A `DispatchSource` memory pressure event source forces an immediate redraw on warning and critical transitions, so spikes appear without waiting for the next 2-second tick.

See [SPEC.md](SPEC.md) for the full behavioral and architectural specification.

## Setup

### Option 1: install from a release

1. Download `MemPressureBar.app.zip` from the [latest release](../../releases/latest) and unzip it into `~/Applications`.
2. The bundle is unsigned, so clear the quarantine flag once:

   ```sh
   xattr -dr com.apple.quarantine ~/Applications/MemPressureBar.app
   ```

3. To run it at login, install the LaunchAgent (see below) or add the app to System Settings > General > Login Items.

### Option 2: build from source (recommended)

Requires macOS 13+ and the Swift toolchain from Xcode Command Line Tools (`xcode-select --install`); no full Xcode needed.

```sh
git clone https://github.com/emartinez-06/mempressure-bar.git
cd mempressure-bar
make install
```

`make install` builds the release binary, assembles `~/Applications/MemPressureBar.app`, writes a LaunchAgent to `~/Library/LaunchAgents/com.eim.mempressure-bar.plist`, and starts it immediately.
The LaunchAgent starts the app at every login and relaunches it if it crashes; quitting from the menu stays quit until the next login.

### Make targets

```sh
make build      # compile only
make install    # build + install app bundle + LaunchAgent, start now
make restart    # rebuild and reinstall (bounces the agent)
make uninstall  # stop the agent, remove the app and plist
make logs       # tail the agent's stderr log
```

## Why a LaunchAgent and not a launch daemon?

Launch daemons run outside the user GUI session and cannot draw menu bar UI.
A per-user LaunchAgent with `RunAtLoad` is the correct mechanism for a menu bar app that starts at login.

## License

[MIT](LICENSE)
