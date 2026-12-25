import Foundation
import AppKit
import SwiftUI

enum TriggerKey: String, CaseIterable, Identifiable, Codable {
    case fnGlobe = "fn"
    case control = "control"
    case option = "option"
    case command = "command"
    case shift = "shift"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fnGlobe: return "Fn / Globe"
        case .control: return "Control (⌃)"
        case .option: return "Option (⌥)"
        case .command: return "Command (⌘)"
        case .shift: return "Shift (⇧)"
        }
    }

    var shortSymbol: String {
        switch self {
        case .fnGlobe: return "fn"
        case .control: return "⌃"
        case .option: return "⌥"
        case .command: return "⌘"
        case .shift: return "⇧"
        }
    }

    var cgFlag: CGEventFlags {
        switch self {
        case .fnGlobe: return .maskSecondaryFn
        case .control: return .maskControl
        case .option: return .maskAlternate
        case .command: return .maskCommand
        case .shift: return .maskShift
        }
    }

    var nsFlag: NSEvent.ModifierFlags {
        switch self {
        case .fnGlobe: return .function
        case .control: return .control
        case .option: return .option
        case .command: return .command
        case .shift: return .shift
        }
    }
}

enum TrackpadAction: String, CaseIterable, Identifiable, Codable {
    case none = "none"

    // Media & Audio
    case playPause = "playPause"
    case nextTrack = "nextTrack"
    case previousTrack = "previousTrack"
    case muteToggle = "muteToggle"
    case volumeUp = "volumeUp"
    case volumeDown = "volumeDown"

    // Display & System
    case brightnessUp = "brightnessUp"
    case brightnessDown = "brightnessDown"
    case screenshotSelection = "screenshotSelection"
    case screenshotFull = "screenshotFull"
    case toggleDarkMode = "toggleDarkMode"
    case sleepDisplay = "sleepDisplay"
    case lockScreen = "lockScreen"
    case emojiPicker = "emojiPicker"

    // Spaces & Windows
    case missionControl = "missionControl"
    case appExpose = "appExpose"
    case showDesktop = "showDesktop"
    case spaceLeft = "spaceLeft"
    case spaceRight = "spaceRight"
    case spotlight = "spotlight"
    case appSwitcher = "appSwitcher"
    case hideApp = "hideApp"
    case minimizeWindow = "minimizeWindow"
    case fullscreenToggle = "fullscreenToggle"
    case quitApp = "quitApp"

    // Browser & Tabs
    case newTab = "newTab"
    case closeTab = "closeTab"
    case reopenClosedTab = "reopenClosedTab"
    case nextTab = "nextTab"
    case prevTab = "prevTab"
    case reload = "reload"
    case addressBar = "addressBar"

    // Editing
    case undo = "undo"
    case redo = "redo"
    case copy = "copy"
    case paste = "paste"
    case cut = "cut"
    case selectAll = "selectAll"
    case find = "find"
    case save = "save"

    // Quick Apps
    case openFinder = "openFinder"
    case openTerminal = "openTerminal"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "None"
        case .playPause: return "Play / Pause"
        case .nextTrack: return "Next Track"
        case .previousTrack: return "Previous Track"
        case .muteToggle: return "Mute / Unmute"
        case .volumeUp: return "Volume Up"
        case .volumeDown: return "Volume Down"
        case .brightnessUp: return "Brightness Up"
        case .brightnessDown: return "Brightness Down"
        case .screenshotSelection: return "Screenshot Area"
        case .screenshotFull: return "Screenshot Full"
        case .toggleDarkMode: return "Toggle Dark Mode"
        case .sleepDisplay: return "Sleep Display"
        case .lockScreen: return "Lock Screen"
        case .emojiPicker: return "Emoji Picker (⌃⌘Space)"
        case .missionControl: return "Mission Control"
        case .appExpose: return "App Exposé"
        case .showDesktop: return "Show Desktop"
        case .spaceLeft: return "Previous Space (⌃←)"
        case .spaceRight: return "Next Space (⌃→)"
        case .spotlight: return "Spotlight (⌘Space)"
        case .appSwitcher: return "Next App (⌘Tab)"
        case .hideApp: return "Hide App (⌘H)"
        case .minimizeWindow: return "Minimize Window (⌘M)"
        case .fullscreenToggle: return "Toggle Full Screen (⌃⌘F)"
        case .quitApp: return "Quit App (⌘Q)"
        case .newTab: return "New Tab (⌘T)"
        case .closeTab: return "Close Tab (⌘W)"
        case .reopenClosedTab: return "Reopen Tab (⇧⌘T)"
        case .nextTab: return "Next Tab (⌃Tab)"
        case .prevTab: return "Previous Tab (⌃⇧Tab)"
        case .reload: return "Reload (⌘R)"
        case .addressBar: return "Address Bar (⌘L)"
        case .undo: return "Undo (⌘Z)"
        case .redo: return "Redo (⇧⌘Z)"
        case .copy: return "Copy (⌘C)"
        case .paste: return "Paste (⌘V)"
        case .cut: return "Cut (⌘X)"
        case .selectAll: return "Select All (⌘A)"
        case .find: return "Find (⌘F)"
        case .save: return "Save (⌘S)"
        case .openFinder: return "Open Finder"
        case .openTerminal: return "Open Terminal"
        }
    }

    var shortLabel: String {
        switch self {
        case .none: return "—"
        case .playPause: return "Play"
        case .nextTrack: return "Next"
        case .previousTrack: return "Prev"
        case .muteToggle: return "Mute"
        case .volumeUp: return "Vol+"
        case .volumeDown: return "Vol-"
        case .brightnessUp: return "Brt+"
        case .brightnessDown: return "Brt-"
        case .screenshotSelection: return "Shot"
        case .screenshotFull: return "Full"
        case .toggleDarkMode: return "Theme"
        case .sleepDisplay: return "Sleep"
        case .lockScreen: return "Lock"
        case .emojiPicker: return "Emoji"
        case .missionControl: return "Spaces"
        case .appExpose: return "Exposé"
        case .showDesktop: return "Desk"
        case .spaceLeft: return "←Spc"
        case .spaceRight: return "Spc→"
        case .spotlight: return "Search"
        case .appSwitcher: return "Switch"
        case .hideApp: return "Hide"
        case .minimizeWindow: return "Min"
        case .fullscreenToggle: return "Max"
        case .quitApp: return "Quit"
        case .newTab: return "Tab+"
        case .closeTab: return "Close"
        case .reopenClosedTab: return "Reopen"
        case .nextTab: return "Tab→"
        case .prevTab: return "←Tab"
        case .reload: return "Reload"
        case .addressBar: return "URL"
        case .undo: return "Undo"
        case .redo: return "Redo"
        case .copy: return "Copy"
        case .paste: return "Paste"
        case .cut: return "Cut"
        case .selectAll: return "All"
        case .find: return "Find"
        case .save: return "Save"
        case .openFinder: return "Finder"
        case .openTerminal: return "Term"
        }
    }

    var symbolName: String {
        switch self {
        case .none: return "minus"
        case .playPause: return "playpause.fill"
        case .nextTrack: return "forward.fill"
        case .previousTrack: return "backward.fill"
        case .muteToggle: return "speaker.slash.fill"
        case .volumeUp: return "speaker.wave.3.fill"
        case .volumeDown: return "speaker.wave.1.fill"
        case .brightnessUp: return "sun.max.fill"
        case .brightnessDown: return "sun.min.fill"
        case .screenshotSelection: return "viewfinder"
        case .screenshotFull: return "camera.fill"
        case .toggleDarkMode: return "circle.lefthalf.filled"
        case .sleepDisplay: return "moon.zzz.fill"
        case .lockScreen: return "lock.fill"
        case .emojiPicker: return "face.smiling"
        case .missionControl: return "rectangle.3.group"
        case .appExpose: return "square.stack.3d.down.right"
        case .showDesktop: return "menubar.dock.rectangle"
        case .spaceLeft: return "arrow.left.square"
        case .spaceRight: return "arrow.right.square"
        case .spotlight: return "magnifyingglass"
        case .appSwitcher: return "macwindow.on.rectangle"
        case .hideApp: return "eye.slash"
        case .minimizeWindow: return "minus.square"
        case .fullscreenToggle: return "arrow.up.left.and.arrow.down.right"
        case .quitApp: return "power"
        case .newTab: return "plus.square"
        case .closeTab: return "xmark.square"
        case .reopenClosedTab: return "arrow.counterclockwise"
        case .nextTab: return "chevron.right.square"
        case .prevTab: return "chevron.left.square"
        case .reload: return "arrow.clockwise"
        case .addressBar: return "globe"
        case .undo: return "arrow.uturn.backward"
        case .redo: return "arrow.uturn.forward"
        case .copy: return "doc.on.doc"
        case .paste: return "doc.on.clipboard"
        case .cut: return "scissors"
        case .selectAll: return "selection.pin.in.out"
        case .find: return "doc.text.magnifyingglass"
        case .save: return "square.and.arrow.down"
        case .openFinder: return "folder.fill"
        case .openTerminal: return "terminal.fill"
        }
    }

    var requiresOverlayHide: Bool {
        self == .screenshotFull || self == .screenshotSelection
    }
}

enum GestureShape: String, CaseIterable, Identifiable, Codable {
    case circle = "circle"
    case check = "check"
    case x = "x"
    case triangle = "triangle"
    case z = "z"
    case v = "v"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .circle: return "Circle (○)"
        case .check: return "Checkmark (✓)"
        case .x: return "Cross (×)"
        case .triangle: return "Triangle (△)"
        case .z: return "Z Shape (Z)"
        case .v: return "V Shape (V)"
        }
    }

    var symbolName: String {
        switch self {
        case .circle: return "circle"
        case .check: return "checkmark"
        case .x: return "xmark"
        case .triangle: return "triangle"
        case .z: return "scribble"
        case .v: return "chevron.down"
        }
    }

    var glyphText: String {
        switch self {
        case .circle: return "○"
        case .check: return "✓"
        case .x: return "×"
        case .triangle: return "△"
        case .z: return "Z"
        case .v: return "V"
        }
    }
}

enum TrackpadZone: Equatable {
    case none
    case leftEdge
    case rightEdge
    case bottomEdge
    case topSlot(Int)
    case topLeftCorner
    case topRightCorner
    case center
}

struct StoredConfig: Codable {
    var isEnabled: Bool = true
    var triggerKey: TriggerKey = .fnGlobe
    var showHUD: Bool = true
    var enableHaptics: Bool = true
    var enableEdgeZones: Bool = true
    var enableTopBar: Bool = true
    var enableCornerTaps: Bool = true
    var enableShapeGestures: Bool = true
    var scrubSensitivity: Double = 1.0
    var topButtons: [TrackpadAction] = [.previousTrack, .playPause, .nextTrack, .screenshotSelection]
    var topLeftTapAction: TrackpadAction = .playPause
    var topRightTapAction: TrackpadAction = .muteToggle
    var shapeBindings: [String: TrackpadAction] = [
        GestureShape.circle.rawValue: .lockScreen,
        GestureShape.check.rawValue: .playPause,
        GestureShape.x.rawValue: .closeTab,
        GestureShape.triangle.rawValue: .missionControl,
        GestureShape.z.rawValue: .undo,
        GestureShape.v.rawValue: .spotlight
    ]
}

@MainActor
final class AppConfig: ObservableObject {
    static let shared = AppConfig()
    private let storageKey = "com.harshvardhan.TrackpadMod.config.v1"

    @Published var isEnabled: Bool { didSet { save() } }
    @Published var triggerKey: TriggerKey { didSet { save() } }
    @Published var showHUD: Bool { didSet { save() } }
    @Published var enableHaptics: Bool { didSet { save() } }
    @Published var enableEdgeZones: Bool { didSet { save() } }
    @Published var enableTopBar: Bool { didSet { save() } }
    @Published var enableCornerTaps: Bool { didSet { save() } }
    @Published var enableShapeGestures: Bool { didSet { save() } }
    @Published var scrubSensitivity: Double { didSet { save() } }
    @Published var topButtons: [TrackpadAction] { didSet { save() } }
    @Published var topLeftTapAction: TrackpadAction { didSet { save() } }
    @Published var topRightTapAction: TrackpadAction { didSet { save() } }
    @Published var shapeBindings: [String: TrackpadAction] { didSet { save() } }

    private init() {
        let loaded: StoredConfig
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(StoredConfig.self, from: data) {
            loaded = decoded
        } else {
            loaded = StoredConfig()
        }

        self.isEnabled = loaded.isEnabled
        self.triggerKey = loaded.triggerKey
        self.showHUD = loaded.showHUD
        self.enableHaptics = loaded.enableHaptics
        self.enableEdgeZones = loaded.enableEdgeZones
        self.enableTopBar = loaded.enableTopBar
        self.enableCornerTaps = loaded.enableCornerTaps
        self.enableShapeGestures = loaded.enableShapeGestures
        self.scrubSensitivity = loaded.scrubSensitivity
        self.topButtons = loaded.topButtons.count == 4 ? loaded.topButtons : StoredConfig().topButtons
        self.topLeftTapAction = loaded.topLeftTapAction
        self.topRightTapAction = loaded.topRightTapAction
        self.shapeBindings = loaded.shapeBindings
    }

    func action(for shape: GestureShape) -> TrackpadAction {
        shapeBindings[shape.rawValue] ?? .none
    }

    func setAction(_ action: TrackpadAction, for shape: GestureShape) {
        shapeBindings[shape.rawValue] = action
    }

    func resetDefaults() {
        let def = StoredConfig()
        isEnabled = def.isEnabled
        triggerKey = def.triggerKey
        showHUD = def.showHUD
        enableHaptics = def.enableHaptics
        enableEdgeZones = def.enableEdgeZones
        enableTopBar = def.enableTopBar
        enableCornerTaps = def.enableCornerTaps
        enableShapeGestures = def.enableShapeGestures
        scrubSensitivity = def.scrubSensitivity
        topButtons = def.topButtons
        topLeftTapAction = def.topLeftTapAction
        topRightTapAction = def.topRightTapAction
        shapeBindings = def.shapeBindings
    }

    private func save() {
        let snapshot = StoredConfig(
            isEnabled: isEnabled,
            triggerKey: triggerKey,
            showHUD: showHUD,
            enableHaptics: enableHaptics,
            enableEdgeZones: enableEdgeZones,
            enableTopBar: enableTopBar,
            enableCornerTaps: enableCornerTaps,
            enableShapeGestures: enableShapeGestures,
            scrubSensitivity: scrubSensitivity,
            topButtons: topButtons,
            topLeftTapAction: topLeftTapAction,
            topRightTapAction: topRightTapAction,
            shapeBindings: shapeBindings
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
