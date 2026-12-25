# Security Policy

## Supported Versions

| Version | Supported |
| ------- | --------- |
| 1.x     | Yes       |

## Permissions & Privacy

TrackpadMod runs completely locally on your Mac with no telemetry, analytics, or network access.

- **Accessibility Access**: Required solely to detect the configured hold-to-wake modifier key, freeze/hide the pointer while zones are active, and dispatch user-configured shortcuts and media keys. No keystrokes, window contents, or touch coordinates are logged, stored, or transmitted.
- **Private Frameworks**: Uses macOS `MultitouchSupport.framework` (for normalized finger coordinates) and `DisplayServices.framework` (for hardware display brightness) via dynamic loading.

## Reporting a Vulnerability

If you discover a security or privacy issue, please open a private security advisory through the repository's **Security → Advisories** tab on GitHub rather than filing a public issue. Include:

- macOS version and Mac model
- Steps to reproduce
- Any relevant console logs or crash reports

I aim to acknowledge reports within 48 hours and address confirmed issues as quickly as possible.
