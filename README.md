# TrackpadMod

A native macOS menu bar app (Swift / SwiftUI / AppKit) that turns your MacBook trackpad into a multi-zone control surface whenever you hold a modifier key.

<p align="center">
  <img src="docs/hud-overlay.png" alt="TrackpadMod active volume HUD" width="460" />
  <img src="docs/hud-idle.png" alt="TrackpadMod glyph legend HUD" width="460" />
</p>

<p align="center">
  <img src="docs/menubar.png" alt="TrackpadMod menu bar popover" width="300" />
  <img src="docs/settings-zones.png" alt="TrackpadMod Zones & Bar settings" width="420" />
</p>

## Features
- **Hold-to-wake activation**: Hold **Fn / Globe** (configurable to Control, Option, Command, or Shift) to freeze and hide the system cursor and activate the trackpad zones. Release to return to normal trackpad behavior.
- **Edge sliders**:
  - **Left edge**: Slide up/down to adjust display brightness (`DisplayServices`).
  - **Right edge**: Slide up/down to adjust system volume (`CoreAudio`).
  - **Bottom edge**: Slide left/right to scrub/skip forward and back in video/media.
- **Edge deadzone**: A quiet buffer strip separates edge sliders from the center canvas so slider drags never misfire as shape gestures.
- **Top edge action bar**: 4 customizable slots — slide across to highlight, lift to run.
- **Quick corner taps**: Top-left (default Play/Pause) and top-right (default Mute/Unmute).
- **Center shape gestures**: Built-in `$1` Unistroke Recognizer (`○`, `✓`, `×`, `△`, `Z`, `V`) with strict matching guards and a faint glyph legend in the HUD.
- **Clean screenshots**: Overlay automatically hides before snapping full or area screenshots.
- **Expanded bindings**: 35+ built-in macOS actions across media, audio, display, spaces, windows, browser tabs, editing, and quick app launchers.

## Build & Run
```zsh
chmod +x build_app.sh
bash build_app.sh
open build/TrackpadMod.app
```

You can also open `Package.swift` directly in Xcode for editing. To build a distributable `.app` bundle with the app icon embedded, use `build_app.sh`.

## Permissions
Grant **Accessibility** access under **System Settings → Privacy & Security → Accessibility** so TrackpadMod can intercept events while the trigger key is held and send media/shortcut actions.

## Security & License
- See [SECURITY.md](SECURITY.md) for privacy details and vulnerability reporting.
- Released under the [MIT License](LICENSE).
