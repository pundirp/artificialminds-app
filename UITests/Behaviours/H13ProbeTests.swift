import XCTest

/// Temporary: what makes the lower part of a sheet grey (h13).
final class H13ProbeTests: FingerCase {
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "h13-\(name)-\(isPad ? "ipad" : "iphone")"; a.lifetime = .keepAlways; add(a)
    }
    private func run(_ mode: String, key: Bool = false, menuField: Bool = false, to: UIDeviceOrientation = .landscapeLeft) {
        let log = NSTemporaryDirectory() + "h13-\(UUID().uuidString).txt"
        launch(environment: ["AM_H13": mode, "AM_H13_LOG": log])
        if menuField {
            openMenu()
            typeWords("mem", into: app.textFields.firstMatch, "the Menu's field")
            tap(inFront(buttons("Close")), "Close")
        } else {
            _ = search(for: "mem")
            if key { pressSearchKey(); sleep(1) }
            tap(inFront(buttons("Done")), "Done")
        }
        sleep(2)
        turn(to)
        tap(inFront(buttons("Menu")), "the Menu button"); sleep(2)
        shot("\(name.split(separator: " ").last ?? "")menu")
        for e in app.scrollViews.allElementsBoundByIndex { say("menu scroll view \(e.identifier) \(e.frame)") }
        say("menu tree " + app.windows.firstMatch.debugDescription.split(separator: "\n").prefix(40).map { String($0.prefix(150)) }.joined(separator: " // "))
        tap(inFront(buttons("Close")), "Close"); sleep(2)
        tap(inFront(buttons("Search")), "Search"); sleep(3)
        shot("\(name.split(separator: " ").last ?? "")search")
        for e in app.scrollViews.allElementsBoundByIndex { say("search scroll view \(e.identifier) \(e.frame)") }
        for l in ((try? String(contentsOfFile: log, encoding: .utf8)) ?? "no log").split(separator: "\n") { print(l) }
    }
    func testBase() { run("") }
    func testResign() { run("resign") }
    func testLater() { run("later") }
    func testNoCatch() { run("nocatch") }
    func testKeyFirst() { run("", key: true) }
    func testMenuField() { run("", menuField: true) }
    func testBaseRight() { run("", to: .landscapeRight) }
}
