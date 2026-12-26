import ObjectiveC
import XCTest

/// After an iPad turn an animation in the app never ends for the test tool, and the tool then waits 60 seconds before
/// every step, while the app answers a finger within half a second (measured on 22 December 2026). This switches that
/// wait off. Finger.swift's own waits, for a thing to stand still, do the work then. It replaces two private methods of
/// the tool, so it says when they are no longer there.
enum ToolWaits {
    nonisolated(unsafe) private static var kept: [(Method, IMP)] = []

    /// Calls `told` after each of the tool's waits that took 20 seconds or more, with the seconds and what had not come to rest.
    /// The wait itself is the tool's own and stays as it is.
    nonisolated(unsafe) private static var told: ((String) -> Void)?
    nonisolated(unsafe) private static var measured = false, inside = false

    static func watch(_ say: @escaping (String) -> Void) {
        told = say
        guard !measured, kept.isEmpty, let process: AnyClass = NSClassFromString("XCUIApplicationProcess") else { return }
        measured = true
        func timed(_ me: AnyObject, _ wait: () -> Void) {
            if inside { return wait() }
            inside = true
            let began = Date()
            wait()
            inside = false
            let took = Date().timeIntervalSince(began)
            guard took >= 20 else { return }
            let left = ["eventLoopHasIdled", "animationsHaveFinished"].map { name -> String in
                guard me.responds(to: NSSelectorFromString(name)), let yes = (me as? NSObject)?.value(forKey: name) as? Bool else { return "\(name) ?" }
                return "\(name) \(yes)"
            }
            told?("the tool waited \(Int(took)) s for the app to come to rest: " + left.joined(separator: ", "))
        }
        typealias One = @convention(c) (AnyObject, Selector, Bool) -> Void
        typealias Two = @convention(c) (AnyObject, Selector, Bool, Bool) -> Void
        let a = NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:"), b = NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:isPreEvent:")
        if let m = class_getInstanceMethod(process, a) {
            let own = unsafeBitCast(method_getImplementation(m), to: One.self)
            let block: @convention(block) (AnyObject, Bool) -> Void = { me, x in timed(me) { own(me, a, x) } }
            method_setImplementation(m, imp_implementationWithBlock(block))
        }
        if let m = class_getInstanceMethod(process, b) {
            let own = unsafeBitCast(method_getImplementation(m), to: Two.self)
            let block: @convention(block) (AnyObject, Bool, Bool) -> Void = { me, x, y in timed(me) { own(me, b, x, y) } }
            method_setImplementation(m, imp_implementationWithBlock(block))
        }
    }

    static func off() {
        guard kept.isEmpty, let process: AnyClass = NSClassFromString("XCUIApplicationProcess") else { return }
        let one: @convention(block) (AnyObject, Bool) -> Void = { _, _ in }
        let two: @convention(block) (AnyObject, Bool, Bool) -> Void = { _, _, _ in }
        for (name, block) in [("waitForQuiescenceIncludingAnimationsIdle:", one as Any),
                              ("waitForQuiescenceIncludingAnimationsIdle:isPreEvent:", two as Any)] {
            guard let m = class_getInstanceMethod(process, NSSelectorFromString(name)) else { continue }
            kept.append((m, method_setImplementation(m, imp_implementationWithBlock(block))))
        }
        if kept.isEmpty { print("FINGER the tool's 60 second wait could not be switched off: this Xcode has other names for it") }
    }

    static func on() {
        for (m, i) in kept { method_setImplementation(m, i) }
        kept = []
    }
}
