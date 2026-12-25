import SwiftUI
import AppKit
import Combine

@main
struct TrackpadModApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        MenuBarExtra("TrackpadMod", systemImage: "rectangle.and.hand.point.up.left.filled") {
            MenuBarView()
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        // Initialize HUD panel controller
        _ = HUDOverlayController.shared

        let config = AppConfig.shared
        let interceptor = EventInterceptor.shared
        let multitouch = MultitouchManager.shared
        let engine = ZoneEngine.shared

        // Sync config updates to EventInterceptor
        config.$triggerKey
            .combineLatest(config.$isEnabled)
            .sink { triggerKey, isEnabled in
                interceptor.updateConfig(triggerKey: triggerKey, isEnabled: isEnabled)
            }
            .store(in: &cancellables)

        interceptor.onTriggerChanged = { active in
            Task { @MainActor in
                engine.setTriggerActive(active)
            }
        }

        multitouch.onTouches = { touches, timestamp in
            Task { @MainActor in
                engine.processTouches(touches, timestamp: timestamp)
            }
        }

        interceptor.updateConfig(triggerKey: config.triggerKey, isEnabled: config.isEnabled)
        interceptor.start()
        multitouch.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        MultitouchManager.shared.stop()
        EventInterceptor.shared.stop()
    }
}
