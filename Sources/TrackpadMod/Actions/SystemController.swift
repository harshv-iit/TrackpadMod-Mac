import Foundation
import AppKit
import CoreAudio
import AudioToolbox
import CoreGraphics

final class SystemController: @unchecked Sendable {
    static let shared = SystemController()
    static let syntheticEventTag: Int64 = 0x54524B50 // "TRKP"

    private typealias DisplayServicesGetBrightnessFn = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias DisplayServicesSetBrightnessFn = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private var fnGetBrightness: DisplayServicesGetBrightnessFn?
    private var fnSetBrightness: DisplayServicesSetBrightnessFn?

    private init() {
        loadDisplayServices()
    }

    private func loadDisplayServices() {
        let path = "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices"
        guard let lib = dlopen(path, RTLD_NOW) else { return }
        if let sym = dlsym(lib, "DisplayServicesGetBrightness") {
            fnGetBrightness = unsafeBitCast(sym, to: DisplayServicesGetBrightnessFn.self)
        }
        if let sym = dlsym(lib, "DisplayServicesSetBrightness") {
            fnSetBrightness = unsafeBitCast(sym, to: DisplayServicesSetBrightnessFn.self)
        }
    }

    // MARK: - Haptics

    func performHaptic(strong: Bool = false) {
        let pattern: NSHapticFeedbackManager.FeedbackPattern = strong ? .levelChange : .alignment
        DispatchQueue.main.async {
            NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
        }
    }

    // MARK: - Volume (CoreAudio)

    private func defaultOutputDeviceID() -> AudioDeviceID {
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )
        return deviceID
    }

    func getVolume() -> Float {
        let deviceID = defaultOutputDeviceID()
        guard deviceID != kAudioObjectUnknown else { return 0.5 }
        var volume: Float32 = 0.5
        var size = UInt32(MemoryLayout<Float32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &volume)
        return status == noErr ? volume : 0.5
    }

    func setVolume(_ value: Float) {
        let clamped = min(max(value, 0), 1)
        let deviceID = defaultOutputDeviceID()
        guard deviceID != kAudioObjectUnknown else { return }
        var volume: Float32 = clamped
        let size = UInt32(MemoryLayout<Float32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectSetPropertyData(deviceID, &address, 0, nil, size, &volume)
    }

    func isMuted() -> Bool {
        let deviceID = defaultOutputDeviceID()
        guard deviceID != kAudioObjectUnknown else { return false }
        var muted: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &muted)
        return status == noErr ? (muted != 0) : false
    }

    @discardableResult
    func toggleMute() -> Bool {
        let deviceID = defaultOutputDeviceID()
        guard deviceID != kAudioObjectUnknown else { return false }
        let next = !isMuted()
        var muted: UInt32 = next ? 1 : 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectSetPropertyData(deviceID, &address, 0, nil, size, &muted)
        return next
    }

    // MARK: - Brightness (DisplayServices)

    func getBrightness() -> Float {
        guard let fnGetBrightness else { return 0.5 }
        var brightness: Float = 0.5
        let status = fnGetBrightness(CGMainDisplayID(), &brightness)
        return status == 0 ? brightness : 0.5
    }

    func setBrightness(_ value: Float) {
        guard let fnSetBrightness else { return }
        let clamped = min(max(value, 0.02), 1.0)
        _ = fnSetBrightness(CGMainDisplayID(), clamped)
    }

    // MARK: - Media & System Actions

    func execute(_ action: TrackpadAction) -> String? {
        switch action {
        case .none:
            return nil

        // Media & Audio
        case .playPause:
            postMediaKey(NX_KEYTYPE_PLAY)
            return "Play / Pause"
        case .nextTrack:
            postMediaKey(NX_KEYTYPE_NEXT)
            return "Next Track"
        case .previousTrack:
            postMediaKey(NX_KEYTYPE_PREVIOUS)
            return "Previous Track"
        case .muteToggle:
            let muted = toggleMute()
            return muted ? "Muted" : "Unmuted"
        case .volumeUp:
            let next = min(getVolume() + 0.0625, 1.0)
            setVolume(next)
            return "Vol \(Int(round(next * 100)))%"
        case .volumeDown:
            let next = max(getVolume() - 0.0625, 0.0)
            setVolume(next)
            return "Vol \(Int(round(next * 100)))%"

        // Display & System
        case .brightnessUp:
            let next = min(getBrightness() + 0.0625, 1.0)
            setBrightness(next)
            return "Bright \(Int(round(next * 100)))%"
        case .brightnessDown:
            let next = max(getBrightness() - 0.0625, 0.02)
            setBrightness(next)
            return "Bright \(Int(round(next * 100)))%"
        case .screenshotSelection:
            postKeyCombo(keyCode: 21, flags: [.maskCommand, .maskShift]) // Cmd+Shift+4
            return "Screenshot Area"
        case .screenshotFull:
            postKeyCombo(keyCode: 20, flags: [.maskCommand, .maskShift]) // Cmd+Shift+3
            return "Screenshot Full"
        case .toggleDarkMode:
            runShell("/usr/bin/osascript", ["-e", "tell app \"System Events\" to tell appearance preferences to set dark mode to not dark mode"])
            return "Dark Mode"
        case .sleepDisplay:
            runShell("/usr/bin/pmset", ["displaysleepnow"])
            return "Sleep Display"
        case .lockScreen:
            postKeyCombo(keyCode: 12, flags: [.maskCommand, .maskControl]) // Cmd+Ctrl+Q
            return "Lock Screen"
        case .emojiPicker:
            postKeyCombo(keyCode: 49, flags: [.maskCommand, .maskControl]) // Ctrl+Cmd+Space
            return "Emoji Picker"

        // Spaces & Windows
        case .missionControl:
            runLaunch("/System/Applications/Mission Control.app")
            return "Mission Control"
        case .appExpose:
            postKeyCombo(keyCode: 125, flags: [.maskControl]) // Ctrl+Down
            return "App Exposé"
        case .showDesktop:
            postKeyCombo(keyCode: 103, flags: []) // F11
            return "Show Desktop"
        case .spaceLeft:
            postKeyCombo(keyCode: 123, flags: [.maskControl]) // Ctrl+Left
            return "Previous Space"
        case .spaceRight:
            postKeyCombo(keyCode: 124, flags: [.maskControl]) // Ctrl+Right
            return "Next Space"
        case .spotlight:
            postKeyCombo(keyCode: 49, flags: [.maskCommand]) // Cmd+Space
            return "Spotlight"
        case .appSwitcher:
            postKeyCombo(keyCode: 48, flags: [.maskCommand]) // Cmd+Tab
            return "Switch App"
        case .hideApp:
            postKeyCombo(keyCode: 4, flags: [.maskCommand]) // Cmd+H
            return "Hide App"
        case .minimizeWindow:
            postKeyCombo(keyCode: 46, flags: [.maskCommand]) // Cmd+M
            return "Minimize"
        case .fullscreenToggle:
            postKeyCombo(keyCode: 3, flags: [.maskCommand, .maskControl]) // Ctrl+Cmd+F
            return "Full Screen"
        case .quitApp:
            postKeyCombo(keyCode: 12, flags: [.maskCommand]) // Cmd+Q
            return "Quit App"

        // Browser & Tabs
        case .newTab:
            postKeyCombo(keyCode: 17, flags: [.maskCommand]) // Cmd+T
            return "New Tab"
        case .closeTab:
            postKeyCombo(keyCode: 13, flags: [.maskCommand]) // Cmd+W
            return "Close Tab"
        case .reopenClosedTab:
            postKeyCombo(keyCode: 17, flags: [.maskCommand, .maskShift]) // Shift+Cmd+T
            return "Reopen Tab"
        case .nextTab:
            postKeyCombo(keyCode: 48, flags: [.maskControl]) // Ctrl+Tab
            return "Next Tab"
        case .prevTab:
            postKeyCombo(keyCode: 48, flags: [.maskControl, .maskShift]) // Ctrl+Shift+Tab
            return "Previous Tab"
        case .reload:
            postKeyCombo(keyCode: 15, flags: [.maskCommand]) // Cmd+R
            return "Reload"
        case .addressBar:
            postKeyCombo(keyCode: 37, flags: [.maskCommand]) // Cmd+L
            return "Address Bar"

        // Editing
        case .undo:
            postKeyCombo(keyCode: 6, flags: [.maskCommand]) // Cmd+Z
            return "Undo"
        case .redo:
            postKeyCombo(keyCode: 6, flags: [.maskCommand, .maskShift]) // Shift+Cmd+Z
            return "Redo"
        case .copy:
            postKeyCombo(keyCode: 8, flags: [.maskCommand]) // Cmd+C
            return "Copy"
        case .paste:
            postKeyCombo(keyCode: 9, flags: [.maskCommand]) // Cmd+V
            return "Paste"
        case .cut:
            postKeyCombo(keyCode: 7, flags: [.maskCommand]) // Cmd+X
            return "Cut"
        case .selectAll:
            postKeyCombo(keyCode: 0, flags: [.maskCommand]) // Cmd+A
            return "Select All"
        case .find:
            postKeyCombo(keyCode: 3, flags: [.maskCommand]) // Cmd+F
            return "Find"
        case .save:
            postKeyCombo(keyCode: 1, flags: [.maskCommand]) // Cmd+S
            return "Save"

        // Quick Apps
        case .openFinder:
            runLaunch("/System/Library/CoreServices/Finder.app")
            return "Finder"
        case .openTerminal:
            runLaunch("/System/Applications/Utilities/Terminal.app")
            return "Terminal"
        }
    }

    func seek(forward: Bool) {
        let keyCode: CGKeyCode = forward ? 124 : 123 // Right / Left arrow
        postKeyCombo(keyCode: keyCode, flags: [])
    }

    // MARK: - Key Injection Helpers

    private let NX_KEYTYPE_PLAY: Int32 = 16
    private let NX_KEYTYPE_NEXT: Int32 = 17
    private let NX_KEYTYPE_PREVIOUS: Int32 = 18

    private func postMediaKey(_ key: Int32) {
        func send(down: Bool) {
            let flags = NSEvent.ModifierFlags(rawValue: down ? 0xa00 : 0xb00)
            let data1 = Int((key << 16) | (down ? 0xa00 : 0xb00))
            guard let ev = NSEvent.otherEvent(
                with: .systemDefined,
                location: .zero,
                modifierFlags: flags,
                timestamp: 0,
                windowNumber: 0,
                context: nil,
                subtype: 8,
                data1: data1,
                data2: -1
            ) else { return }
            ev.cgEvent?.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventTag)
            ev.cgEvent?.post(tap: .cghidEventTap)
        }
        send(down: true)
        send(down: false)
    }

    private func postKeyCombo(keyCode: CGKeyCode, flags: CGEventFlags) {
        let source = CGEventSource(stateID: .hidSystemState)
        if let down = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
           let up = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) {
            down.flags = flags
            up.flags = flags
            down.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventTag)
            up.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventTag)
            down.post(tap: .cghidEventTap)
            up.post(tap: .cghidEventTap)
        }
    }

    private func runLaunch(_ appPath: String) {
        let url = URL(fileURLWithPath: appPath)
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, _ in }
    }

    private func runShell(_ launchPath: String, _ arguments: [String]) {
        DispatchQueue.global(qos: .userInitiated).async {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: launchPath)
            task.arguments = arguments
            try? task.run()
        }
    }
}
