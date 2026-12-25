import Foundation
import CoreGraphics
import SwiftUI

@MainActor
final class ZoneEngine: ObservableObject {
    static let shared = ZoneEngine()

    // Published HUD state
    @Published var isVisible = false
    @Published var isPreviewMode = false
    @Published var activeZone: TrackpadZone = .none
    @Published var hoveredTopSlot: Int? = nil
    @Published var touchPoint: CGPoint? = nil // normalized 0...1 (bottom-left)
    @Published var strokePoints: [CGPoint] = []
    @Published var volumeLevel: Float = 0.5
    @Published var brightnessLevel: Float = 0.5
    @Published var feedbackTitle: String? = nil
    @Published var feedbackSymbol: String? = nil
    @Published var scrubDirection: Int = 0 // -1 left, 0 none, 1 right
    @Published var isAccessibilityGranted: Bool = false

    private var activeFingerID: Int32? = nil
    private var startPoint: CGPoint = .zero
    private var lastPoint: CGPoint = .zero
    private var touchStartTime: Double = 0
    private var initialValue: Float = 0
    private var scrubAccumulator: CGFloat = 0
    private var strokeStarted = false
    private var feedbackClearTask: Task<Void, Never>? = nil

    // Slightly wider edges + deadzone buffer between sliders and shape canvas
    private let edgeWidth: CGFloat = 0.19
    private let edgeDeadzone: CGFloat = 0.035
    private let topHeight: CGFloat = 0.19
    private let bottomHeight: CGFloat = 0.20
    private let cornerWidth: CGFloat = 0.22

    private init() {
        volumeLevel = SystemController.shared.getVolume()
        brightnessLevel = SystemController.shared.getBrightness()
        isAccessibilityGranted = EventInterceptor.shared.checkAccessibility(prompt: false)
    }

    @discardableResult
    func refreshAccessibility(prompt: Bool = false) -> Bool {
        let granted = EventInterceptor.shared.checkAccessibility(prompt: prompt)
        isAccessibilityGranted = granted
        if granted && !EventInterceptor.shared.isTapActive {
            EventInterceptor.shared.start()
        }
        return granted
    }

    func setTriggerActive(_ active: Bool) {
        if active {
            volumeLevel = SystemController.shared.getVolume()
            brightnessLevel = SystemController.shared.getBrightness()
            isPreviewMode = false
            if AppConfig.shared.showHUD {
                isVisible = true
            }
        } else {
            resetTouchState()
            if !isPreviewMode {
                isVisible = false
            }
        }
    }

    func togglePreviewHUD() {
        isPreviewMode.toggle()
        if isPreviewMode {
            volumeLevel = SystemController.shared.getVolume()
            brightnessLevel = SystemController.shared.getBrightness()
            isVisible = true
        } else if !EventInterceptor.shared.isTriggerActive {
            isVisible = false
        }
    }

    func processTouches(_ touches: [TrackpadTouch], timestamp: Double) {
        guard AppConfig.shared.isEnabled, EventInterceptor.shared.isTriggerActive else {
            if activeFingerID != nil {
                resetTouchState()
            }
            return
        }

        let liveTouches = touches.filter { $0.isTouching }

        if let currentID = activeFingerID {
            if let match = touches.first(where: { $0.identifier == currentID }) {
                if match.isLift {
                    handleTouchUp(at: match.position, timestamp: timestamp)
                } else if match.isTouching {
                    handleTouchMove(to: match.position, timestamp: timestamp)
                }
            } else if liveTouches.isEmpty {
                handleTouchUp(at: lastPoint, timestamp: timestamp)
            }
        } else if let first = liveTouches.first {
            activeFingerID = first.identifier
            handleTouchDown(at: first.position, timestamp: timestamp)
        }
    }

    private func handleTouchDown(at point: CGPoint, timestamp: Double) {
        startPoint = point
        lastPoint = point
        touchPoint = point
        touchStartTime = timestamp
        scrubAccumulator = 0
        scrubDirection = 0
        strokeStarted = false
        strokePoints.removeAll()

        let config = AppConfig.shared
        let zone = classifyZone(point, config: config)
        activeZone = zone

        switch zone {
        case .rightEdge:
            initialValue = SystemController.shared.getVolume()
            volumeLevel = initialValue
            if config.enableHaptics { SystemController.shared.performHaptic() }

        case .leftEdge:
            initialValue = SystemController.shared.getBrightness()
            brightnessLevel = initialValue
            if config.enableHaptics { SystemController.shared.performHaptic() }

        case .topSlot(let idx):
            hoveredTopSlot = idx
            if config.enableHaptics { SystemController.shared.performHaptic() }

        case .topLeftCorner, .topRightCorner:
            if config.enableHaptics { SystemController.shared.performHaptic() }

        case .bottomEdge:
            if config.enableHaptics { SystemController.shared.performHaptic() }

        case .center:
            if config.enableShapeGestures {
                strokeStarted = true
                strokePoints = [point]
            }

        case .none:
            break
        }
    }

    private func handleTouchMove(to point: CGPoint, timestamp: Double) {
        let config = AppConfig.shared
        touchPoint = point

        switch activeZone {
        case .rightEdge:
            let deltaY = Float(point.y - startPoint.y)
            let newVol = min(max(initialValue + deltaY * 1.15, 0), 1)
            SystemController.shared.setVolume(newVol)
            volumeLevel = newVol
            showFeedback("\(Int(round(newVol * 100)))%", symbol: newVol <= 0.01 ? "speaker.slash.fill" : "speaker.wave.2.fill", duration: 0.7)

        case .leftEdge:
            let deltaY = Float(point.y - startPoint.y)
            let newBright = min(max(initialValue + deltaY * 1.15, 0.02), 1)
            SystemController.shared.setBrightness(newBright)
            brightnessLevel = newBright
            showFeedback("\(Int(round(newBright * 100)))%", symbol: "sun.max.fill", duration: 0.7)

        case .bottomEdge:
            let dx = point.x - lastPoint.x
            scrubAccumulator += dx
            let stepThreshold = max(0.035, 0.08 / CGFloat(max(config.scrubSensitivity, 0.4)))
            if scrubAccumulator >= stepThreshold {
                scrubAccumulator -= stepThreshold
                SystemController.shared.seek(forward: true)
                scrubDirection = 1
                showFeedback("Forward", symbol: "goforward.5", duration: 0.5)
                if config.enableHaptics { SystemController.shared.performHaptic() }
            } else if scrubAccumulator <= -stepThreshold {
                scrubAccumulator += stepThreshold
                SystemController.shared.seek(forward: false)
                scrubDirection = -1
                showFeedback("Back", symbol: "gobackward.5", duration: 0.5)
                if config.enableHaptics { SystemController.shared.performHaptic() }
            }

        case .topSlot:
            if point.y >= 1.0 - topHeight - 0.06 {
                let nextSlot = slotIndex(for: point.x)
                if nextSlot != hoveredTopSlot {
                    hoveredTopSlot = nextSlot
                    activeZone = .topSlot(nextSlot)
                    if config.enableHaptics { SystemController.shared.performHaptic() }
                }
            } else {
                hoveredTopSlot = nil
            }

        case .center:
            if strokeStarted && hypot(point.x - lastPoint.x, point.y - lastPoint.y) > 0.006 {
                strokePoints.append(point)
            }

        case .topLeftCorner, .topRightCorner, .none:
            break
        }

        lastPoint = point
    }

    private func handleTouchUp(at point: CGPoint, timestamp: Double) {
        let config = AppConfig.shared
        let duration = timestamp - touchStartTime
        let movedDistance = hypot(point.x - startPoint.x, point.y - startPoint.y)

        switch activeZone {
        case .topSlot:
            if let slot = hoveredTopSlot, slot >= 0, slot < config.topButtons.count {
                let action = config.topButtons[slot]
                triggerAction(action, enableHaptics: config.enableHaptics)
            }

        case .topLeftCorner:
            if duration < 0.35 && movedDistance < 0.08 {
                triggerAction(config.topLeftTapAction, enableHaptics: config.enableHaptics)
            }

        case .topRightCorner:
            if duration < 0.35 && movedDistance < 0.08 {
                triggerAction(config.topRightTapAction, enableHaptics: config.enableHaptics)
            }

        case .center:
            if config.enableShapeGestures && strokePoints.count >= 12 {
                if let match = ShapeRecognizer.shared.recognize(strokePoints) {
                    let action = config.action(for: match.shape)
                    if action != .none {
                        triggerAction(
                            action,
                            prefix: "\(match.shape.glyphText) ",
                            overrideSymbol: match.shape.symbolName,
                            enableHaptics: config.enableHaptics
                        )
                    } else {
                        showFeedback("\(match.shape.glyphText) Unassigned", symbol: match.shape.symbolName, duration: 1.0)
                    }
                } else if movedDistance > 0.14 && duration > 0.14 {
                    // Only show error for deliberate center strokes, never accidental slider approaches
                    showFeedback("Shape not recognized", symbol: "questionmark.circle", duration: 0.75)
                }
            }

        case .leftEdge, .rightEdge, .bottomEdge, .none:
            break
        }

        resetTouchState()
    }

    private func triggerAction(
        _ action: TrackpadAction,
        prefix: String = "",
        overrideSymbol: String? = nil,
        enableHaptics: Bool
    ) {
        guard action != .none else { return }

        if action.requiresOverlayHide {
            // Instantly dismiss overlay so full/area screenshots never capture the HUD
            HUDOverlayController.shared.hideImmediately()
            Task { @MainActor in
                // Allow WindowServer 2-3 frames to composite cleanly without the HUD
                try? await Task.sleep(nanoseconds: 160_000_000)
                let label = SystemController.shared.execute(action)
                if enableHaptics { SystemController.shared.performHaptic(strong: true) }

                // Give the snapshot a moment before restoring HUD if trigger key is still held
                try? await Task.sleep(nanoseconds: 220_000_000)
                HUDOverlayController.shared.restoreIfActive()
                if let label {
                    self.showFeedback("\(prefix)\(label)", symbol: overrideSymbol ?? action.symbolName, duration: 1.0)
                }
            }
            return
        }

        if let label = SystemController.shared.execute(action) {
            showFeedback("\(prefix)\(label)", symbol: overrideSymbol ?? action.symbolName, duration: 1.0)
            if enableHaptics { SystemController.shared.performHaptic(strong: true) }
        }
    }

    private func resetTouchState() {
        activeFingerID = nil
        touchPoint = nil
        activeZone = .none
        hoveredTopSlot = nil
        scrubDirection = 0
        strokeStarted = false
        strokePoints.removeAll()
    }

    private func classifyZone(_ point: CGPoint, config: AppConfig) -> TrackpadZone {
        // Corner taps take priority at the very top left/right corners
        if config.enableCornerTaps && point.y >= 1.0 - topHeight {
            if point.x <= cornerWidth && config.topLeftTapAction != .none {
                return .topLeftCorner
            }
            if point.x >= 1.0 - cornerWidth && config.topRightTapAction != .none {
                return .topRightCorner
            }
        }

        // Top button bar
        if config.enableTopBar && point.y >= 1.0 - topHeight {
            return .topSlot(slotIndex(for: point.x))
        }

        // Edge sliders
        if config.enableEdgeZones {
            if point.x >= 1.0 - edgeWidth {
                return .rightEdge
            }
            if point.x <= edgeWidth {
                return .leftEdge
            }
            if point.y <= bottomHeight {
                return .bottomEdge
            }

            // Quiet deadzone strip separating edge sliders from the shape drawing canvas
            let insideDeadzone =
                point.x < edgeWidth + edgeDeadzone ||
                point.x > 1.0 - edgeWidth - edgeDeadzone ||
                point.y < bottomHeight + edgeDeadzone
            if insideDeadzone {
                return .none
            }
        }

        // Center shape drawing pad
        if config.enableShapeGestures {
            return .center
        }

        return .none
    }

    private func slotIndex(for x: CGFloat) -> Int {
        let normalized = min(max((x - 0.12) / 0.76, 0), 0.999)
        return Int(normalized * 4)
    }

    private func showFeedback(_ title: String, symbol: String, duration: Double) {
        feedbackTitle = title
        feedbackSymbol = symbol
        feedbackClearTask?.cancel()
        feedbackClearTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self.feedbackTitle = nil
            self.feedbackSymbol = nil
            self.scrubDirection = 0
        }
    }
}
