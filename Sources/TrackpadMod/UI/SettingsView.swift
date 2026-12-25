import SwiftUI
import AppKit

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettingsTab()
                .tabItem {
                    Label("General", systemImage: "gearshape")
                }

            ZonesSettingsTab()
                .tabItem {
                    Label("Zones & Bar", systemImage: "rectangle.split.3x3")
                }

            ShapesSettingsTab()
                .tabItem {
                    Label("Shapes", systemImage: "scribble.variable")
                }
        }
        .frame(width: 500, height: 390)
        .padding(12)
    }
}

private struct GeneralSettingsTab: View {
    @ObservedObject var config = AppConfig.shared
    @ObservedObject var engine = ZoneEngine.shared

    var body: some View {
        Form {
            Section("Activation") {
                Toggle("Enable TrackpadMod", isOn: $config.isEnabled)
                Picker("Hold Modifier Key", selection: $config.triggerKey) {
                    ForEach(TriggerKey.allCases) { key in
                        Text(key.label).tag(key)
                    }
                }
                Toggle("Show glowing HUD overlay while holding key", isOn: $config.showHUD)
                Toggle("Subtle haptic feedback", isOn: $config.enableHaptics)
            }

            Section("Permissions & Hardware") {
                HStack {
                    Text("Accessibility Access")
                    Spacer()
                    if engine.isAccessibilityGranted {
                        Label("Granted", systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else {
                        Button("Open Settings") {
                            _ = engine.refreshAccessibility(prompt: true)
                            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .controlSize(.small)
                    }
                }
                HStack {
                    Text("Trackpad Devices")
                    Spacer()
                    Text("\(MultitouchManager.shared.deviceCount) detected")
                        .foregroundColor(.secondary)
                }
                HStack {
                    Button(engine.isPreviewMode ? "Hide HUD Preview" : "Preview HUD") {
                        engine.togglePreviewHUD()
                    }
                    Spacer()
                    Button("Reset Defaults", role: .destructive) {
                        config.resetDefaults()
                    }
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            _ = engine.refreshAccessibility(prompt: false)
        }
    }
}

private struct ZonesSettingsTab: View {
    @ObservedObject var config = AppConfig.shared

    var body: some View {
        Form {
            Section("Edges") {
                Toggle("Enable Edge Sliders (Left: Brightness, Right: Volume, Bottom: Seek)", isOn: $config.enableEdgeZones)
                HStack {
                    Text("Bottom Seek Sensitivity")
                    Slider(value: $config.scrubSensitivity, in: 0.5...2.5, step: 0.1)
                    Text(String(format: "%.1fx", config.scrubSensitivity))
                        .monospacedDigit()
                        .frame(width: 34)
                }
            }

            Section("Top Edge Buttons (Slide & Lift)") {
                Toggle("Enable Top Edge Button Bar", isOn: $config.enableTopBar)
                ForEach(0..<4, id: \.self) { index in
                    Picker("Slot \(index + 1)", selection: Binding(
                        get: { config.topButtons[index] },
                        set: { config.topButtons[index] = $0 }
                    )) {
                        ForEach(TrackpadAction.allCases) { action in
                            Label(action.label, systemImage: action.symbolName).tag(action)
                        }
                    }
                }
            }

            Section("Corner Taps") {
                Toggle("Enable Quick Corner Taps", isOn: $config.enableCornerTaps)
                Picker("Top-Left Corner Tap", selection: $config.topLeftTapAction) {
                    ForEach(TrackpadAction.allCases) { action in
                        Text(action.label).tag(action)
                    }
                }
                Picker("Top-Right Corner Tap", selection: $config.topRightTapAction) {
                    ForEach(TrackpadAction.allCases) { action in
                        Text(action.label).tag(action)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct ShapesSettingsTab: View {
    @ObservedObject var config = AppConfig.shared

    var body: some View {
        Form {
            Section("Center Shape Drawing") {
                Toggle("Enable Shape Gesture Recognition", isOn: $config.enableShapeGestures)
                Text("Hold \(config.triggerKey.label) and draw a single continuous stroke in the center of your trackpad.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Shape Actions") {
                ForEach(GestureShape.allCases) { shape in
                    Picker(shape.label, selection: Binding(
                        get: { config.action(for: shape) },
                        set: { config.setAction($0, for: shape) }
                    )) {
                        ForEach(TrackpadAction.allCases) { action in
                            Label(action.label, systemImage: action.symbolName).tag(action)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
