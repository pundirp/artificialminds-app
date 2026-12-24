import XCTest

// Temporary, for branch fable/widget-1224-h19 alone: puts the widget on the simulator's Home Screen and takes pictures.
final class H19WidgetProbe: XCTestCase {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    private func shot(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["H19_OUT"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir + "/" + name + ".png"))
    }

    private func press(_ label: String, _ stage: XCUIApplication) {
        let e = stage.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH[c] %@", label))
        let first = e.firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 15), "no \(label)")
        let all = e.allElementsBoundByIndex
        (all.first { $0.isHittable && $0.elementType == .button } ?? all.first { $0.isHittable } ?? first).tap()
        sleep(2)
    }

    func testPlace() {
        let env = ProcessInfo.processInfo.environment
        let n = Int(env["H19_FAMILY"] ?? "") ?? 0, tag = env["H19_TAG"] ?? "x"
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline"]
        app.launch(); sleep(4); shot("\(tag)-\(n)-0-app")
        XCUIDevice.shared.press(.home); sleep(2)
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).press(forDuration: 1.6); sleep(2)
        press("Edit", board)
        press("Add Widget", board)
        let field = board.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 15), "no search field")
        field.tap(); sleep(1); field.typeText("Artificial"); sleep(2)
        let ours = board.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Artificial Minds"))
        XCTAssertTrue(ours.firstMatch.waitForExistence(timeout: 10), "the app is not in the list")
        let rows = ours.allElementsBoundByIndex.filter { $0.isHittable }
        (rows.first { $0.elementType == .cell || $0.elementType == .button } ?? rows.first ?? ours.firstMatch).tap()
        sleep(8)
        let ipad = board.frame.width > 700
        for _ in 0..<n {
            board.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.55))
                .press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: ipad ? 0.4 : 0.15, dy: 0.55)))
            sleep(2)
        }
        sleep(6); shot("\(tag)-\(n)-1-preview")
        press("Add Widget", board)
        XCUIDevice.shared.press(.home); sleep(12); shot("\(tag)-\(n)-2-home")
        sleep(12); shot("\(tag)-\(n)-3-home")
    }
}
