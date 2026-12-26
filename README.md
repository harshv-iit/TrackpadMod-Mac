<div align="center">
  <img src="docs/app-icon.png" width="112" height="112" alt="TrackpadMod icon" />
  <h1>TrackpadMod</h1>
  <p><strong>Turn your MacBook trackpad into a multi-zone control surface whenever you hold a modifier key.</strong></p>
  <p>
    <a href="https://github.com/harshv-iit/TrackpadMod-Mac/releases/tag/v1"><strong>⬇ Download Latest Release</strong></a> ·
    <a href="#features">Features</a> ·
    <a href="#build--run">Build &amp; Run</a> ·
    <a href="SECURITY.md">Security</a>
  </p>
  <p><strong>macOS 14+</strong> · <strong>Pure Swift</strong> · <strong>MIT License</strong></p>
</div>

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
  - **Left edge**: Slide up/down to adjust display brightness (`DisplayServices`, private API — targets the main/built-in display only via `CGMainDisplayID()`; external monitors are not supported. Built for macOS 14+, tested on macOS 27.3).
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

TrackpadMod runs completely locally with zero keystroke logging, telemetry, or network calls — see [SECURITY.md](SECURITY.md) for full details on privacy and private framework usage.

If you download a prebuilt release and macOS Gatekeeper blocks the first launch (unnotarized build), go to **System Settings → Privacy & Security → Open Anyway**, or clear the quarantine attribute in Terminal:
```zsh
xattr -cr /Applications/TrackpadMod.app
```
*(Replace the path if you keep `TrackpadMod.app` somewhere else, such as `build/TrackpadMod.app`.)*

## License
- Released under the [MIT License](LICENSE).
