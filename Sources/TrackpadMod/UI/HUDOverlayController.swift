import AppKit
import SwiftUI
import Combine

@MainActor
final class HUDOverlayController {
    static let shared = HUDOverlayController()

    private var panel: NSPanel?
    private var cancellable: AnyCancellable?
    private var isTemporarilyHidden = false

    private init() {
        setupPanel()
        observeVisibility()
    }

    private func setupPanel() {
        let contentView = HUDView()
        let hostingView = NSHostingView(rootView: contentView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 426, height: 281)

        let p = NSPanel(
            contentRect: hostingView.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.ignoresMouseEvents = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        p.contentView = hostingView
        panel = p
    }

    private func observeVisibility() {
        cancellable = ZoneEngine.shared.$isVisible
            .receive(on: RunLoop.main)
            .sink { [weak self] visible in
                guard let self else { return }
                if visible {
                    if !self.isTemporarilyHidden {
                        self.show()
                    }
                } else {
                    self.hide()
                }
            }
    }

    /// Instantly hides the overlay without animation so screenshots never capture it.
    func hideImmediately() {
        isTemporarilyHidden = true
        guard let panel else { return }
        panel.alphaValue = 0
        panel.orderOut(nil)
    }

    /// Restores the overlay if the user is still holding the trigger key or previewing.
    func restoreIfActive() {
        isTemporarilyHidden = false
        if ZoneEngine.shared.isVisible {
            show()
        }
    }

    private func show() {
        guard let panel else { return }
        if let screen = activeScreen() {
            let visible = screen.visibleFrame
            let x = visible.midX - panel.frame.width / 2
            let y = visible.minY + 42
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.14
            panel.animator().alphaValue = 1.0
        }
    }

    private func hide() {
        guard let panel, panel.isVisible else { return }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.14
            panel.animator().alphaValue = 0.0
        }, completionHandler: {
            Task { @MainActor in
                panel.orderOut(nil)
            }
        })
    }

    private func activeScreen() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main
    }
}
