import ObjectiveC
import XCTest

/// After an iPad turn an animation in the app never ends for the test tool, and the tool then waits 60 seconds before
/// every step, while the app answers a finger within half a second (measured on 22 December 2026). This switches that
/// wait off. Finger.swift's own waits, for a thing to stand still, do the work then. It replaces two private methods of
/// the tool, so it says when they are no longer there.
enum ToolWaits {
    nonisolated(unsafe) private static var kept: [(Method, IMP)] = []

    /// Now and then the same happens as the keyboard comes or goes: 3 of 22 tries on an iPhone SE in run 52013344707, and one search test
    /// in each whole run on an iPad. The app's main thread is idle and it answers a tap, but three such waits in a row ended the test at
    /// its three minutes. So after 15 seconds the screen is looked at. When animations alone were left and nothing moves there but the
    /// cursor of a text field, the wait is over, and `say` is told. From then on the picture tells: before and after each act the app's
    /// loop has to be idle, as ever, and after it the screen has to stand still but for that cursor. Whatever else moves for 10 seconds
    /// gets the tool's whole wait. So a frozen app, whose own loop is busy, and an animation that a reader sees without end still hold
    /// the test until its three minutes are over. What goes by unseen: an endless motion as thin and as low as a cursor, inside a field.
    /// After such a wait also what begins between two acts, and what moves over or in a web page: a page's own motions are none of the
    /// app's, and a picture cannot tell the two apart. The look after the 15 seconds passes over nothing but the cursor.
    nonisolated(unsafe) private static var told: ((String) -> Void)?
    nonisolated(unsafe) private static var measured = false, inside = false, byPicture = false

    static func watch(_ say: @escaping (String) -> Void) {
        told = say
        inside = false
        byPicture = false
        patience?.set(whole)                 // a test that ended inside a shorter wait left that one behind
        guard !measured, kept.isEmpty, let process: AnyClass = NSClassFromString("XCUIApplicationProcess") else { return }
        measured = true
        typealias One = @convention(c) (AnyObject, Selector, Bool) -> Void
        typealias Two = @convention(c) (AnyObject, Selector, Bool, Bool) -> Void
        let a = NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:"), b = NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:isPreEvent:")
        if let m = class_getInstanceMethod(process, a) {
            let own = unsafeBitCast(method_getImplementation(m), to: One.self)
            let block: @convention(block) (AnyObject, Bool) -> Void = { me, x in waited(me, x, before: false) { own(me, a, $0) } }
            method_setImplementation(m, imp_implementationWithBlock(block))
        }
        if let m = class_getInstanceMethod(process, b) {
            let own = unsafeBitCast(method_getImplementation(m), to: Two.self)
            let block: @convention(block) (AnyObject, Bool, Bool) -> Void = { me, x, y in waited(me, x, before: y) { own(me, b, $0, y) } }
            method_setImplementation(m, imp_implementationWithBlock(block))
        }
    }

    /// One wait of the tool, before a finger's act or after it. `own` is its own way to do it: for the app's loop alone, or with its
    /// animations. A picture of an iPad's screen takes a third of a second, so the picture is looked at after an act alone.
    private static func waited(_ me: AnyObject, _ animations: Bool, before: Bool, _ own: (Bool) -> Void) {
        if inside { return own(animations) }
        inside = true
        defer { inside = false }
        func seconds(_ act: () -> Void) -> Double {
            let began = Date()
            act()
            return Date().timeIntervalSince(began)
        }
        func says(_ name: String) -> Bool? {
            me.responds(to: NSSelectorFromString(name)) ? (me as? NSObject)?.value(forKey: name) as? Bool : nil
        }
        var took = 0.0
        if byPicture {
            own(false)
            if before || standsStill(for: 0.2, within: 10, passingOverPages: true) { return }
        } else {
            took = seconds { if let patience { patience.at(most: 15) { own(animations) } } else { own(animations) } }
            guard took >= 14 else { return }
            if says("eventLoopHasIdled") == true, says("animationsHaveFinished") == false, standsStill(for: 3, within: 7, passingOverPages: false) {
                byPicture = true
                told?("the tool waited \(Int(took)) s for an animation, and nothing moves on the screen: from here on the picture tells")
                return
            }
            if patience == nil { told?(held(took, says)); return }
        }
        let more = seconds { own(animations) }
        guard more >= 20 else { return byPicture = false }        // the tool sees the end again
        told?(held(took + more, says))
    }

    private static func held(_ took: Double, _ says: (String) -> Bool?) -> String {
        let loop = says("eventLoopHasIdled"), still = says("animationsHaveFinished")
        return "the tool waited \(Int(took)) s for the app to come to rest, " + (loop == true && still == false ? "and something on the screen moves without end"
            : "the app's loop idle: \(loop.map(String.init) ?? "not known"), animations over: \(still.map(String.init) ?? "not known")")
    }

    /// How long the tool waits at most: two functions of its own. When an Xcode has other names for them, its waits keep their 60 seconds.
    private struct Patience {
        let get: @convention(c) () -> Double, set: @convention(c) (Double) -> Void
        func at(most seconds: Double, _ act: () -> Void) {
            set(min(ToolWaits.whole, seconds))
            act()
            set(ToolWaits.whole)
        }
    }
    private static let whole = patience?.get() ?? 60
    private static let patience: Patience? = {
        let all = UnsafeMutableRawPointer(bitPattern: -2)         // RTLD_DEFAULT
        guard let get = dlsym(all, "_XCTApplicationStateTimeout"), let set = dlsym(all, "_XCTSetApplicationStateTimeout") else {
            print("FINGER the tool's 60 second wait could not be made shorter: this Xcode has other names for it")
            return nil
        }
        return Patience(get: unsafeBitCast(get, to: (@convention(c) () -> Double).self), set: unsafeBitCast(set, to: (@convention(c) (Double) -> Void).self))
    }()

    /// Whether the screen comes to stand still for so many seconds, but for the cursor of a text field and, when asked, a web page.
    private static func standsStill(for seconds: Double, within most: Double, passingOverPages: Bool) -> Bool {
        func shot() -> (picture: CGImage, data: CFData, size: CGSize)? {
            let image = XCUIScreen.main.screenshot().image
            guard let cg = image.cgImage, cg.bitsPerPixel == 32, let data = cg.dataProvider?.data else { return nil }
            return (cg, data, image.size)
        }
        let end = Date().addingTimeInterval(most)
        repeat {
            guard let a = shot() else { return false }
            let until = Date().addingTimeInterval(seconds)
            var still = true
            while still, Date() < until {
                usleep(100_000)
                guard let b = shot(), CFDataGetLength(a.data) == CFDataGetLength(b.data), a.picture.bytesPerRow == b.picture.bytesPerRow else { return false }
                if let change = changed(a.data, b.data, a.picture, a.size) { still = isACursor(change) || (passingOverPages && isOverAPage(change)) }
            }
            if still { return true }
        } while Date() < end
        return false
    }

    /// The box round every point that differs in two pictures of the screen, in the screen's points; nil when none does.
    private static func changed(_ a: CFData, _ b: CFData, _ like: CGImage, _ screen: CGSize) -> CGRect? {
        guard let a = CFDataGetBytePtr(a), let b = CFDataGetBytePtr(b) else { return nil }
        let line = like.bytesPerRow, wide = like.width
        var from = wide, to = -1, top = -1, foot = -1
        for y in 0..<like.height where memcmp(a + y * line, b + y * line, wide * 4) != 0 {
            func differs(_ x: Int) -> Bool { memcmp(a + y * line + x * 4, b + y * line + x * 4, 4) != 0 }
            if top < 0 { top = y }
            foot = y
            var x = 0
            while x < from, !differs(x) { x += 1 }
            from = min(from, x)
            x = wide - 1
            while x > to, !differs(x) { x -= 1 }
            to = max(to, x)
        }
        guard top >= 0 else { return nil }
        // On its side the picture lies as the panel has it, and no place in it is known here.
        guard (wide > like.height) == (screen.width > screen.height) else { return CGRect(origin: .zero, size: screen) }
        let k = CGFloat(wide) / screen.width
        return CGRect(x: CGFloat(from) / k, y: CGFloat(top) / k, width: CGFloat(to - from + 1) / k, height: CGFloat(foot - top + 1) / k)
    }

    /// The cursor is a thin upright line inside a text field.
    private static func isACursor(_ change: CGRect) -> Bool {
        guard change.width <= 4, change.height <= 44 else { return false }
        let app = XCUIApplication()
        return [app.textFields, app.searchFields, app.textViews].contains { $0.allElementsBoundByIndex.contains { $0.frame.insetBy(dx: -2, dy: -2).contains(change) } }
    }

    /// Inside the frame of a web page that no sheet covers. What the app draws over the page lies there too.
    private static func isOverAPage(_ change: CGRect) -> Bool {
        XCUIApplication().webViews.allElementsBoundByIndex.contains { $0.frame.contains(change) && $0.isHittable }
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
