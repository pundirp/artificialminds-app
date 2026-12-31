import XCTest

/// duet/app22, brief 22, job 5: the app's icon wherever the system shows it. After the look of 31 December (UITests/M54IconProbe.swift on
/// fable/gloss-icon-1231-m54-look). Pictures alone, whole and close.
final class DuetIcon {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let say: (String) -> Void, shot: (String) -> Void, close: (String, CGRect?) -> Void
    init(say: @escaping (String) -> Void, shot: @escaping (String) -> Void, close: @escaping (String, CGRect?) -> Void) { self.say = say; self.shot = shot; self.close = close }
    private var pad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private func nap(_ t: Double) { Thread.sleep(forTimeInterval: t) }
    private func at(_ x: Double, _ y: Double) -> XCUICoordinate { board.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
    private func home() { XCUIDevice.shared.press(.home); nap(1.3); if XCUIApplication(bundleIdentifier: "org.artificial-minds.app").state == .runningForeground { board.activate(); nap(1.5) } }
    private func find() -> CGRect? {
        home(); home()
        for _ in 0..<5 { let i = board.icons["Artificial Minds"].firstMatch
            if i.exists, i.isHittable, i.frame.minX >= 0, i.frame.maxX <= board.frame.width + 1 { return i.frame }
            at(0.9, 0.7).press(forDuration: 0.05, thenDragTo: at(0.1, 0.7)); nap(1.6) }
        return nil
    }
    private func press(_ words: String, _ wait: Double = 6) -> Bool {
        let e = board.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH[c] %@", words)); guard e.firstMatch.waitForExistence(timeout: wait) else { return false }
        let all = e.allElementsBoundByIndex; (all.first { $0.isHittable && $0.elementType == .button } ?? all.first { $0.isHittable } ?? e.firstMatch).tap(); nap(1.5); return true
    }
    private func look(_ name: String) -> String {
        guard let f = find() else { shot(name + "-none"); return "the icon is on no page" }
        nap(0.8); shot(name); close(name + "-close", f.insetBy(dx: -14, dy: -10)); return "icon at \(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))"
    }
    private func edit() -> Bool { for _ in 0..<3 { at(0.5, pad ? 0.72 : 0.66).press(forDuration: 1.7); nap(1.5); if board.buttons["Edit"].firstMatch.waitForExistence(timeout: 2.5) { return press("Edit") }; home(); _ = find() }; return false }
    func perform(_ verb: String, _ s: [String: Any], _ name: String) -> String {
        switch verb {
        case "i-home": return look(name)
        case "i-style":   // Default, Dark, Clear, Tinted in the Home Screen's own panel; then a place on its sliders, when asked
            guard find() != nil, edit(), press("Customize") else { shot(name + "-stuck"); home(); return "NO PANEL" }
            var did = press(s["to"] as? String ?? "Dark") ? "chosen" : "NOT THERE"; nap(1)
            let sl = board.sliders.allElementsBoundByIndex; did += ", \(sl.count) sliders"
            if let v = s["slide"] as? [NSNumber] { for (k, x) in v.enumerated() where k < sl.count { sl[k].coordinate(withNormalizedOffset: CGVector(dx: x.doubleValue, dy: 0.5)).tap(); nap(0.7) } }
            if let t = s["tone"] as? [NSNumber] { at(t[0].doubleValue, t[1].doubleValue).tap(); nap(1) }
            if let h = s["hue"] as? [NSNumber] { at(h[0].doubleValue, h[1].doubleValue).press(forDuration: 0.1, thenDragTo: at(h[2].doubleValue, h[1].doubleValue), withVelocity: .slow, thenHoldForDuration: 0.3); nap(1.2) }
            shot(name + "-panel"); home(); home(); nap(3); return did + ", " + look(name)
        case "i-switcher":
            let app = XCUIApplication(bundleIdentifier: "org.artificial-minds.app"); app.activate(); nap(3)
            at(0.5, 0.999).press(forDuration: 0.05, thenDragTo: at(0.5, 0.55), withVelocity: .slow, thenHoldForDuration: 1.4); nap(1.5); shot(name); home(); return "looked"
        case "i-spotlight":
            home(); at(0.5, 0.4).press(forDuration: 0.05, thenDragTo: at(0.5, 0.75)); nap(2); let f = XCUIApplication(bundleIdentifier: "com.apple.Spotlight").textFields.firstMatch
            guard f.waitForExistence(timeout: 6) else { shot(name + "-none"); return "no field" }; f.typeText("Artificial Minds"); nap(4); shot(name); close(name + "-close", nil); home(); home(); return "looked"
        case "i-settings":
            let p = XCUIApplication(bundleIdentifier: "com.apple.Preferences"); p.launch(); nap(2.5)
            let apps = p.descendants(matching: .any).matching(NSPredicate(format: "label == 'Apps'")).firstMatch
            for _ in 0..<8 where !(apps.exists && apps.isHittable) { (p.collectionViews.firstMatch.exists ? p.collectionViews.firstMatch : p.windows.firstMatch).swipeUp(); nap(0.7) }
            guard apps.exists, apps.isHittable else { shot(name + "-none"); return "no Apps" }; apps.tap(); nap(2); shot(name)
            let ours = p.descendants(matching: .any).matching(NSPredicate(format: "label == 'Artificial Minds'")).firstMatch
            if ours.waitForExistence(timeout: 5), ours.isHittable { close(name + "-row", ours.frame.insetBy(dx: -4, dy: -4)); ours.tap(); nap(2); shot(name + "-page"); home(); return "looked" }; home(); return "the app is not in the list"
        case "i-list":
            guard find() != nil, edit(), press("Add Widget") else { shot(name + "-stuck"); home(); return "NO LIST" }
            let f = board.searchFields.firstMatch; if f.waitForExistence(timeout: 10) { f.tap(); nap(1); f.typeText("Artificial"); nap(3) }; shot(name); home(); home(); return "looked"
        default: return "UNKNOWN VERB"
        }
    }
}
