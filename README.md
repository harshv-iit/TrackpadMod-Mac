# TrackpadMod

A native macOS menu bar app (Swift / SwiftUI / AppKit) that turns your MacBook trackpad into a multi-zone control surface whenever you hold a modifier key.

## Features
- **Hold-to-wake activation**: Hold **Fn / Globe** (configurable to Control, Option, Command, or Shift) to freeze/hide the system cursor and activate the trackpad zones. Release to return to normal trackpad behavior.
- **Edge sliders**:
  - **Left edge**: Slide up/down to adjust display brightness (`DisplayServices`).
  - **Right edge**: Slide up/down to adjust system volume (`CoreAudio`).
  - **Bottom edge**: Slide left/right to scrub/skip forward and back in video/media.
- **Top edge action bar**: 4 customizable slots — slide across to highlight, lift to run.
- **Quick corner taps**: Top-left (default Play/Pause) and top-right (default Mute/Unmute).
- **Center shape gestures**: Built-in `$1` Unistroke Recognizer (`○`, `✓`, `×`, `△`, `Z`, `V`) with strict matching guards, edge deadzones, and a faint glyph legend in the HUD.
- **Clean screenshots**: Overlay automatically hides before snapping full or area screenshots.
- **Floating HUD**: Translucent non-activating overlay showing active zones, levels, finger position, stroke trail, and feedback badges.

## Build & Run
```zsh
chmod +x build_app.sh
bash build_app.sh
open build/TrackpadMod.app
```

You can also open `Package.swift` directly in Xcode.

## Permissions
Grant **Accessibility** access under **System Settings → Privacy & Security → Accessibility** so TrackpadMod can intercept events while the trigger key is held and send media/shortcut actions.
