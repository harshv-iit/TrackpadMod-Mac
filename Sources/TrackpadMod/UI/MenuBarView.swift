import SwiftUI
import AppKit

struct MenuBarView: View {
    @ObservedObject var config = AppConfig.shared
    @ObservedObject var engine = ZoneEngine.shared
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: "rectangle.and.hand.point.up.left.filled")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(config.isEnabled ? .accentColor : .secondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("TrackpadMod")
                        .font(.system(size: 13, weight: .semibold))
                    Text(statusText)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Toggle("", isOn: $config.isEnabled)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
            }

            if !engine.isAccessibilityGranted {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Accessibility permission required", systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.orange)
                    HStack(spacing: 6) {
                        Button("Grant Access") {
                            _ = engine.refreshAccessibility(prompt: true)
                            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .controlSize(.small)
                        .buttonStyle(.borderedProminent)

                        Button("Recheck") {
                            _ = engine.refreshAccessibility(prompt: false)
                        }
                        .controlSize(.small)
                    }
                }
                .padding(8)
                .background(Color.orange.opacity(0.12))
                .cornerRadius(8)
            }

            Divider()

            // Quick Trigger Picker
            HStack {
                Text("Hold key")
                    .font(.system(size: 12))
                Spacer()
                Picker("", selection: $config.triggerKey) {
                    ForEach(TriggerKey.allCases) { key in
                        Text(key.label).tag(key)
                    }
                }
                .labelsHidden()
                .frame(width: 130)
            }

            // Quick HUD preview
            Button {
                engine.togglePreviewHUD()
            } label: {
                HStack {
                    Image(systemName: engine.isPreviewMode ? "eye.slash" : "eye")
                    Text(engine.isPreviewMode ? "Hide HUD Preview" : "Preview Trackpad HUD")
                    Spacer()
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 12))
            .padding(.vertical, 2)

            Divider()

            HStack {
                Button("Settings…") {
                    openSettings()
                    NSApp.activate(ignoringOtherApps: true)
                }
                .keyboardShortcut(",", modifiers: .command)

                Spacer()

                Button("Quit") {
                    NSApp.terminate(nil)
                }
                .keyboardShortcut("q", modifiers: .command)
            }
        }
        .padding(14)
        .frame(width: 270)
        .onAppear {
            _ = engine.refreshAccessibility(prompt: false)
        }
    }

    private var statusText: String {
        if !config.isEnabled { return "Paused" }
        if !engine.isAccessibilityGranted { return "Waiting for permission" }
        if MultitouchManager.shared.deviceCount == 0 { return "No trackpad detected" }
        return "Hold \(config.triggerKey.label) to activate"
    }
}
