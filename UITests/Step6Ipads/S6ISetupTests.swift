import XCTest

/// Step 6 ipads: the system settings the journeys need, set as a person would set them in the Settings app.
class S6ISettingsBase: S6IBase {
    var prefs: XCUIApplication { XCUIApplication(bundleIdentifier: "com.apple.Preferences") }

    /// Taps the first element whose label is `label` (a cell, a static text or a button), scrolling a little.
    @discardableResult
    func tapLabel(_ p: XCUIApplication, _ label: String, swipes: Int = 6) -> Bool {
        let q = p.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label))
        for i in 0...swipes {
            let e = q.firstMatch
            if e.exists && e.isHittable { e.tap(); sleep(2); return true }
            if i < swipes { p.swipeUp(velocity: .slow) }
        }
        say("settings: '\(label)' not found")
        return false
    }

    /// Settings > Multitasking & Gestures > `option` ("Full Screen Apps", "Windowed Apps", "Stage Manager").
    func setMultitasking(_ option: String) {
        let p = prefs
        if p.state != .notRunning { p.terminate() }
        p.launch()
        sleep(2)
        tapLabel(p, "Multitasking & Gestures")
        let ok = tapLabel(p, option)
        shot("settings-multitasking-\(option)")
        say("multitasking \(option): \(ok)")
        if p.state != .notRunning { p.terminate() }
    }

    /// Settings > Accessibility > `section` > the switch named `name`, set to `on`.
    func setAccessibility(_ section: String, _ name: String, on: Bool) {
        let p = prefs
        if p.state != .notRunning { p.terminate() }
        p.launch()
        sleep(2)
        tapLabel(p, "Accessibility")
        tapLabel(p, section)
        let sw = p.switches.matching(NSPredicate(format: "label == %@", name)).firstMatch
        for _ in 0..<6 where !(sw.exists && sw.isHittable) { p.swipeUp(velocity: .slow) }
        if sw.exists {
            let isOn = (sw.value as? String) == "1"
            if isOn != on { sw.tap(); sleep(1); if (sw.value as? String) == (isOn ? "1" : "0") { sw.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap() } }
            sleep(1)
            say("accessibility \(section) > \(name) now \(String(describing: sw.value))")
        } else { say("accessibility switch \(name) not found") }
        shot("settings-\(name)-\(on ? "on" : "off")")
        if p.state != .notRunning { p.terminate() }
    }
}

final class S6ISetupTests: S6ISettingsBase {
    func testFullScreen() { setMultitasking("Full Screen Apps") }
}
