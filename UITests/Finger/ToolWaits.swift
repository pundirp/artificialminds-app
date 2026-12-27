import ObjectiveC
import XCTest

/// After an iPad turn an animation in the app never ends for the test tool, and the tool then waits 60 seconds before
/// every step, while the app answers a finger within half a second (measured on 22 December 2026). This switches that
/// wait off. Finger.swift's own waits, for a thing to stand still, do the work then. It replaces two private methods of
/// the tool, so it says when they are no longer there.
enum ToolWaits {
    nonisolated(unsafe) private static var kept: [(Method, IMP)] = []

    /// Now and then the same happens as the keyboard goes away, mostly on an iPhone SE: 3 of 22 tries in run 52013344707. The app's
    /// main thread was idle, its picture stood still and it answered a tap, but three such waits in a row ended the test at its three
    /// minutes. So a wait of 20 seconds or more is told to `say`, and when animations alone were left and nothing moves on the screen,
    /// the test goes on without the tool's wait until its end. An app whose own loop is busy is a frozen app, and an animation that a
    /// reader sees without end is a fault: in both the tool goes on waiting, and the test ends at its three minutes.
    nonisolated(unsafe) private static var told: ((String) -> Void)?
    nonisolated(unsafe) private static var measured = false, inside = false

    static func watch(_ say: @escaping (String) -> Void) {
        told = say
        inside = false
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
            func says(_ name: String) -> Bool? {
                me.responds(to: NSSelectorFromString(name)) ? (me as? NSObject)?.value(forKey: name) as? Bool : nil
            }
            let loop = says("eventLoopHasIdled"), still = says("animationsHaveFinished"), alone = loop == true && still == false, moves = alone && screenMoves()
            told?("the tool waited \(Int(took)) s for the app to come to rest, " + (moves ? "and something on the screen moves without end"
                  : alone ? "for an animation alone, and nothing moves on the screen: from here on it does not wait"
                  : "the app's loop idle: \(loop.map(String.init) ?? "not known"), animations over: \(still.map(String.init) ?? "not known")"))
            if alone, !moves { off() }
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

    /// Whether any point of the screen changes within three seconds. A picture that cannot be read counts as a change.
    private static func screenMoves() -> Bool {
        func points() -> Data? { XCUIScreen.main.screenshot().image.cgImage?.dataProvider?.data as Data? }
        guard let first = points(), let wide = XCUIScreen.main.screenshot().image.cgImage?.bytesPerRow else { return true }
        let end = Date().addingTimeInterval(3)
        while Date() < end {
            usleep(130_000)
            if let now = points(), now != first {
                var rows = [Int](), columns = [Int]()
                now.withUnsafeBytes { n in
                    first.withUnsafeBytes { f in
                        for i in stride(from: 0, to: min(n.count, f.count), by: 4) where n[i] != f[i] {
                            rows.append(i / wide)
                            columns.append(i % wide / 4)
                        }
                    }
                }
                told?("what moves: \(rows.count) points of the picture, rows \(rows.min() ?? -1) to \(rows.max() ?? -1), columns \(columns.min() ?? -1) to \(columns.max() ?? -1)")
                return true
            }
        }
        return false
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
