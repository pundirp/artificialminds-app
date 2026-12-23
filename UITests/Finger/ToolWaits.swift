import ObjectiveC
import XCTest

/// After an iPad turn an animation in the app never ends for the test tool, and the tool then waits 60 seconds before
/// every step, while the app answers a finger within half a second (measured on 22 December 2026). This switches that
/// wait off. Finger.swift's own waits, for a thing to stand still, do the work then. It replaces two private methods of
/// the tool, so it says when they are no longer there.
enum ToolWaits {
    nonisolated(unsafe) private static var kept: [(Method, IMP)] = []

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
