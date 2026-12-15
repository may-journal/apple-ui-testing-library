#if canImport(UIKit)
import ObjectiveC
import UIKit

/// The private calls a touch needs, each looked up once. Nil unless the app runs on an iOS
/// Simulator and every call resolves.
@MainActor
struct TouchCalls {
    static let shared: TouchCalls? = {
        #if targetEnvironment(simulator)
        TouchCalls()
        #else
        nil
        #endif
    }()

    private typealias SetLocation = @convention(c) (NSObject, Selector, CGPoint, Bool) -> Void
    private typealias SetFlag = @convention(c) (NSObject, Selector, Bool) -> Void
    private typealias SetCount = @convention(c) (NSObject, Selector, Int) -> Void
    private typealias SetTime = @convention(c) (NSObject, Selector, Double) -> Void
    private typealias AddTouch = @convention(c) (NSObject, Selector, NSObject, Bool) -> Void
    private typealias CreateHand =
        @convention(c) (
            CFAllocator?, UInt64, UInt32, UInt32, UInt32, UInt32, UInt32, Double, Double, Double,
            Double, Double, Bool, Bool, UInt32
        ) -> Unmanaged<AnyObject>?
    private typealias CreateFinger =
        @convention(c) (
            CFAllocator?, UInt64, UInt32, UInt32, UInt32, Double, Double, Double, Double, Double,
            Double, Double, Double, Double, Double, Bool, Bool, UInt32
        ) -> Unmanaged<AnyObject>?
    private typealias SetInteger = @convention(c) (AnyObject, UInt32, Int32, UInt32) -> Void
    private typealias Append = @convention(c) (AnyObject, AnyObject, UInt32) -> Void

    private let createHand: CreateHand
    private let createFinger: CreateFinger
    private let setInteger: SetInteger
    private let append: Append

    private init?() {
        func symbol<T>(_ name: String, as type: T.Type) -> T? {
            dlsym(UnsafeMutableRawPointer(bitPattern: -2), name).map {
                unsafeBitCast($0, to: T.self)
            }
        }
        guard let createHand = symbol("IOHIDEventCreateDigitizerEvent", as: CreateHand.self),
            let createFinger = symbol(
                "IOHIDEventCreateDigitizerFingerEventWithQuality", as: CreateFinger.self),
            let setInteger = symbol("IOHIDEventSetIntegerValueWithOptions", as: SetInteger.self),
            let append = symbol("IOHIDEventAppendEvent", as: Append.self)
        else { return nil }
        (self.createHand, self.createFinger) = (createHand, createFinger)
        (self.setInteger, self.append) = (setInteger, append)
        let touch = UITouch()
        let needed = [
            "_setLocationInWindow:resetPrevious:", "setPhase:", "setTapCount:", "setTimestamp:",
            "setWindow:", "setView:", "_setHidEvent:",
        ]
        let eventNeeds = [
            "_clearTouches", "_setHIDEvent:", "_addTouch:forDelayedDelivery:",
            "_addGestureRecognizersFromContainer:toTouch:",
        ]
        guard needed.allSatisfy({ touch.responds(to: NSSelectorFromString($0)) }),
            UIApplication.shared.responds(to: NSSelectorFromString("_touchesEvent")),
            let events = NSClassFromString("UITouchesEvent") as? NSObject.Type,
            eventNeeds.allSatisfy({ events.instancesRespond(to: NSSelectorFromString($0)) })
        else { return nil }
    }

    func setLocation(_ touch: UITouch, _ point: CGPoint, reset: Bool) {
        let selector = NSSelectorFromString("_setLocationInWindow:resetPrevious:")
        guard let method = class_getMethodImplementation(UITouch.self, selector) else { return }
        unsafeBitCast(method, to: SetLocation.self)(touch, selector, point, reset)
    }

    /// Sets a flag the touch answers, if it answers it on this system.
    func setFlag(_ touch: UITouch, _ name: String, _ value: Bool) {
        let selector = NSSelectorFromString(name)
        guard touch.responds(to: selector),
            let method = class_getMethodImplementation(UITouch.self, selector)
        else { return }
        unsafeBitCast(method, to: SetFlag.self)(touch, selector, value)
    }

    func setCount(_ touch: UITouch, _ name: String, _ value: Int) {
        let selector = NSSelectorFromString(name)
        guard touch.responds(to: selector),
            let method = class_getMethodImplementation(UITouch.self, selector)
        else { return }
        unsafeBitCast(method, to: SetCount.self)(touch, selector, value)
    }

    func setTime(_ touch: UITouch, _ time: TimeInterval, _ name: String = "setTimestamp:") {
        let selector = NSSelectorFromString(name)
        guard let method = class_getMethodImplementation(UITouch.self, selector) else { return }
        unsafeBitCast(method, to: SetTime.self)(touch, selector, time)
    }

    /// The app's one touches event, which UIKit reuses for every touch it delivers.
    func touchesEvent() -> UIEvent? {
        UIApplication.shared.perform(NSSelectorFromString("_touchesEvent"))?
            .takeUnretainedValue() as? UIEvent
    }

    /// The gesture container `view` holds at `point`, found as UIKit's own hit test finds it,
    /// when it is not the view itself.
    func container(in view: UIView, at point: CGPoint, _ event: UIEvent?) -> NSObject? {
        typealias Make =
            @convention(c) (AnyObject, Selector, CGPoint, Double, UIEvent?) -> Unmanaged<NSObject>?
        let make = NSSelectorFromString("contextWithPoint:radius:event:")
        let hit = NSSelectorFromString("_hitTestWithContext:")
        guard let contextClass = NSClassFromString("_UIHitTestContext"),
            let maker = object_getClass(contextClass),
            let method = class_getMethodImplementation(maker, make), view.responds(to: hit),
            let context = unsafeBitCast(method, to: Make.self)(contextClass, make, point, 0, event)?
                .takeUnretainedValue(),
            let found = view.perform(hit, with: context)?.takeUnretainedValue() as? NSObject,
            found !== view
        else { return nil }
        return found
    }

    func addTouch(_ touch: UITouch, to event: UIEvent) {
        let selector = NSSelectorFromString("_addTouch:forDelayedDelivery:")
        guard let method = class_getMethodImplementation(type(of: event), selector) else { return }
        unsafeBitCast(method, to: AddTouch.self)(event, selector, touch, false)
    }

    /// A hand's digitizer event holding one finger at `point`, as the display sends.
    func handEvent(at point: CGPoint, phase: UITouch.Phase, time: TimeInterval) -> AnyObject? {
        let stamp = Self.machTime(time)
        // The digitizer's transducer and event kinds, as IOKit's headers number them.
        let hand: UInt32 = 3
        let (range, touching): (UInt32, UInt32) = (1, 2)
        let position: UInt32 = 4
        // The field that marks a digitizer built into the display, and its options.
        let (integrated, options): (UInt32, UInt32) = (11 << 16 | 25, 0xF000_0000)
        guard
            let handEvent = createHand(
                kCFAllocatorDefault, stamp, hand, 0, 0, touching, 0, 0, 0, 0, 0, 0, true, true, 0
            )?.takeRetainedValue()
        else { return nil }
        setInteger(handEvent, integrated, 1, options)
        let down = phase != .ended && phase != .cancelled
        let mask = phase == .moved ? position : range | touching
        guard
            let finger = createFinger(
                kCFAllocatorDefault, stamp, 1, 2, mask, point.x, point.y, 0, 0, 0, 5, 5, 1, 1, 1,
                down, down, 0
            )?.takeRetainedValue()
        else { return nil }
        setInteger(finger, integrated, 1, options)
        append(handEvent, finger, 0)
        return handEvent
    }

    /// Uptime seconds as Mach ticks, the clock a digitizer event carries.
    private static func machTime(_ seconds: TimeInterval) -> UInt64 {
        var base = mach_timebase_info_data_t()
        mach_timebase_info(&base)
        return UInt64(seconds * 1_000_000_000) * UInt64(base.denom) / UInt64(base.numer)
    }
}
#endif
