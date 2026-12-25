import Foundation
import AppKit
import ApplicationServices
import CoreGraphics

final class EventInterceptor: @unchecked Sendable {
    static let shared = EventInterceptor()

    var onTriggerChanged: ((Bool) -> Void)?
    private(set) var isTriggerActive = false
    private(set) var isAccessibilityGranted = false
    private(set) var isTapActive = false

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var fallbackMonitor: Any?
    private var localMonitor: Any?

    private var targetFlag: CGEventFlags = .maskSecondaryFn
    private var targetNSFlag: NSEvent.ModifierFlags = .function
    private var appEnabled: Bool = true
    private var isCursorLocked = false

    private init() {
        isAccessibilityGranted = AXIsProcessTrusted()
    }

    func updateConfig(triggerKey: TriggerKey, isEnabled: Bool) {
        targetFlag = triggerKey.cgFlag
        targetNSFlag = triggerKey.nsFlag
        appEnabled = isEnabled
        if !isEnabled && isTriggerActive {
            setTriggerActive(false)
        }
    }

    @discardableResult
    func checkAccessibility(prompt: Bool = false) -> Bool {
        if prompt {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            isAccessibilityGranted = AXIsProcessTrustedWithOptions(options)
        } else {
            isAccessibilityGranted = AXIsProcessTrusted()
        }
        return isAccessibilityGranted
    }

    func start() {
        stop()
        checkAccessibility(prompt: false)
        setupFallbackMonitors()
        setupEventTap()
    }

    func stop() {
        unlockCursor()

        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            runLoopSource = nil
        }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
            eventTap = nil
        }
        isTapActive = false

        if let m = fallbackMonitor {
            NSEvent.removeMonitor(m)
            fallbackMonitor = nil
        }
        if let m = localMonitor {
            NSEvent.removeMonitor(m)
            localMonitor = nil
        }
        setTriggerActive(false)
    }

    func lockCursor() {
        guard !isCursorLocked else { return }
        isCursorLocked = true
        CGAssociateMouseAndMouseCursorPosition(boolean_t(0))
        CGDisplayHideCursor(CGMainDisplayID())
    }

    func unlockCursor() {
        guard isCursorLocked else { return }
        isCursorLocked = false
        CGAssociateMouseAndMouseCursorPosition(boolean_t(1))
        CGDisplayShowCursor(CGMainDisplayID())
    }

    private func setupFallbackMonitors() {
        fallbackMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleNSFlags(event.modifierFlags)
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleNSFlags(event.modifierFlags)
            return event
        }
    }

    private func handleNSFlags(_ flags: NSEvent.ModifierFlags) {
        guard !isTapActive else { return }
        guard appEnabled else {
            setTriggerActive(false)
            return
        }
        let active = flags.contains(targetNSFlag)
        setTriggerActive(active)
    }

    private func setupEventTap() {
        let mask: CGEventMask =
            (1 << CGEventType.flagsChanged.rawValue) |
            (1 << CGEventType.mouseMoved.rawValue) |
            (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.leftMouseDragged.rawValue) |
            (1 << CGEventType.leftMouseUp.rawValue) |
            (1 << CGEventType.rightMouseDown.rawValue) |
            (1 << CGEventType.rightMouseDragged.rawValue) |
            (1 << CGEventType.rightMouseUp.rawValue) |
            (1 << CGEventType.scrollWheel.rawValue)

        let callback: CGEventTapCallBack = { _, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let interceptor = Unmanaged<EventInterceptor>.fromOpaque(refcon).takeUnretainedValue()
            return interceptor.handleCGEvent(type: type, event: event)
        }

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: selfPtr
        ) else {
            isTapActive = false
            return
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        isTapActive = true
    }

    private func handleCGEvent(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        guard appEnabled else {
            if isTriggerActive {
                setTriggerActive(false)
            }
            return Unmanaged.passUnretained(event)
        }

        if type == .flagsChanged {
            let active = event.flags.contains(targetFlag)
            setTriggerActive(active)
            return Unmanaged.passUnretained(event)
        }

        // Suppress trackpad pointer & scroll events while trigger key is held
        if isTriggerActive {
            switch type {
            case .mouseMoved, .leftMouseDown, .leftMouseDragged, .leftMouseUp,
                 .rightMouseDown, .rightMouseDragged, .rightMouseUp, .scrollWheel:
                // Never intercept synthetic events we posted ourselves
                if event.getIntegerValueField(.eventSourceUserData) == SystemController.syntheticEventTag {
                    return Unmanaged.passUnretained(event)
                }
                return nil
            default:
                break
            }
        }

        return Unmanaged.passUnretained(event)
    }

    private func setTriggerActive(_ active: Bool) {
        guard active != isTriggerActive else { return }
        isTriggerActive = active
        if active {
            lockCursor()
        } else {
            unlockCursor()
        }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.onTriggerChanged?(active)
        }
    }
}
