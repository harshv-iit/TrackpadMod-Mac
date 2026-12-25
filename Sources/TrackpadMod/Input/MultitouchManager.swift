import Foundation
import CoreGraphics

struct TrackpadTouch: Sendable {
    let identifier: Int32
    let state: Int32 // 1:startInRange 2:hoverInRange 3:makeTouch 4:touching 5:breakTouch 6:linger 7:outOfRange
    let position: CGPoint // normalized 0...1 (origin bottom-left)
    let velocity: CGPoint
    let timestamp: Double

    var isTouching: Bool {
        state == 3 || state == 4
    }

    var isLift: Bool {
        state == 5 || state == 6 || state == 7
    }
}

private struct MTPoint {
    var x: Float
    var y: Float
}

private struct MTVector {
    var position: MTPoint
    var velocity: MTPoint
}

private struct MTTouch {
    var frame: Int32
    var timestamp: Double
    var identifier: Int32
    var state: Int32
    var fingerID: Int32
    var handID: Int32
    var normalized: MTVector
    var size: Float
    var zero1: Int32
    var angle: Float
    var majorAxis: Float
    var minorAxis: Float
    var absolute: MTVector
    var field14: Int32
    var field15: Int32
    var zDensity: Float
}

private typealias MTDeviceRef = UnsafeMutableRawPointer
private typealias MTContactCallback = @convention(c) (
    MTDeviceRef?,
    UnsafeMutableRawPointer?,
    Int32,
    Double,
    Int32
) -> Int32

private typealias MTDeviceCreateListFn = @convention(c) () -> Unmanaged<CFArray>?
private typealias MTRegisterContactFrameCallbackFn = @convention(c) (MTDeviceRef?, MTContactCallback?) -> Void
private typealias MTDeviceStartFn = @convention(c) (MTDeviceRef?, Int32) -> Void
private typealias MTDeviceStopFn = @convention(c) (MTDeviceRef?) -> Void
private typealias MTUnregisterContactFrameCallbackFn = @convention(c) (MTDeviceRef?, MTContactCallback?) -> Void

final class MultitouchManager: @unchecked Sendable {
    static let shared = MultitouchManager()

    var onTouches: (([TrackpadTouch], Double) -> Void)?
    private(set) var isRunning = false
    private(set) var deviceCount = 0

    private var handle: UnsafeMutableRawPointer?
    private var devices: [MTDeviceRef] = []

    private var fnCreateList: MTDeviceCreateListFn?
    private var fnRegister: MTRegisterContactFrameCallbackFn?
    private var fnUnregister: MTUnregisterContactFrameCallbackFn?
    private var fnStart: MTDeviceStartFn?
    private var fnStop: MTDeviceStopFn?

    private init() {
        loadFramework()
    }

    private func loadFramework() {
        let path = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"
        guard let lib = dlopen(path, RTLD_NOW) else {
            return
        }
        handle = lib

        if let sym = dlsym(lib, "MTDeviceCreateList") {
            fnCreateList = unsafeBitCast(sym, to: MTDeviceCreateListFn.self)
        }
        if let sym = dlsym(lib, "MTRegisterContactFrameCallback") {
            fnRegister = unsafeBitCast(sym, to: MTRegisterContactFrameCallbackFn.self)
        }
        if let sym = dlsym(lib, "MTUnregisterContactFrameCallback") {
            fnUnregister = unsafeBitCast(sym, to: MTUnregisterContactFrameCallbackFn.self)
        }
        if let sym = dlsym(lib, "MTDeviceStart") {
            fnStart = unsafeBitCast(sym, to: MTDeviceStartFn.self)
        }
        if let sym = dlsym(lib, "MTDeviceStop") {
            fnStop = unsafeBitCast(sym, to: MTDeviceStopFn.self)
        }
    }

    func start() {
        guard !isRunning else { return }
        guard let fnCreateList, let fnRegister, let fnStart else { return }

        guard let unmanagedList = fnCreateList() else { return }
        let list = unmanagedList.takeRetainedValue()
        let count = CFArrayGetCount(list)
        deviceCount = count
        devices.removeAll()

        let callback: MTContactCallback = { _, rawTouchesPtr, numTouches, timestamp, _ in
            var touches: [TrackpadTouch] = []
            if let rawTouchesPtr, numTouches > 0 {
                let touchesPtr = rawTouchesPtr.assumingMemoryBound(to: MTTouch.self)
                touches.reserveCapacity(Int(numTouches))
                for i in 0..<Int(numTouches) {
                    let t = touchesPtr[i]
                    let x = CGFloat(min(max(t.normalized.position.x, 0), 1))
                    let y = CGFloat(min(max(t.normalized.position.y, 0), 1))
                    let vx = CGFloat(t.normalized.velocity.x)
                    let vy = CGFloat(t.normalized.velocity.y)
                    touches.append(
                        TrackpadTouch(
                            identifier: t.identifier,
                            state: t.state,
                            position: CGPoint(x: x, y: y),
                            velocity: CGPoint(x: vx, y: vy),
                            timestamp: timestamp
                        )
                    )
                }
            }
            MultitouchManager.shared.onTouches?(touches, timestamp)
            return 0
        }

        for i in 0..<count {
            if let raw = CFArrayGetValueAtIndex(list, i) {
                let device = UnsafeMutableRawPointer(mutating: raw)
                fnRegister(device, callback)
                fnStart(device, 0)
                devices.append(device)
            }
        }

        isRunning = !devices.isEmpty
    }

    func stop() {
        guard isRunning else { return }
        for device in devices {
            fnUnregister?(device, nil)
            fnStop?(device)
        }
        devices.removeAll()
        isRunning = false
    }

    deinit {
        stop()
    }
}
