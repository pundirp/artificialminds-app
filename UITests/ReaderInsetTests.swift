import XCTest

/// QA-065. Run on the unfolded Duo. Its tall orientation is landscape left.
@MainActor
final class ReaderInsetTests: XCTestCase {
    func testChapterLabelsClearPersistentHeaderAfterTurns() {
        continueAfterFailure = false
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        let app = XCUIApplication()
        device.orientation = .portrait
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder",
                               "-introDismissed", "YES", "-uiTestingLateAddress",
                               "https://artificial-minds.org/can-artificial-minds-feel/can-artificial-minds-feel.html"]
        app.launch()
        let contents = app.buttons["Contents"].firstMatch
        let list = app.scrollViews["contents-list"].firstMatch
        let web = app.webViews.firstMatch
        XCTAssertTrue(web.waitForExistence(timeout: 30))
        XCTAssertTrue(contents.wait(for: \.isHittable, toEqual: true, timeout: 15))
        func checkChapter(_ number: Int, _ numeral: String) {
            let column = list.exists
            if !column { contents.tap() }
            let row = app.buttons["contents-ch\(number)"].firstMatch
            XCTAssertTrue(list.waitForExistence(timeout: 6))
            for _ in 0..<4 {
                if row.exists && row.isHittable { break }
                if number == 2 { list.swipeDown(velocity: .slow) }
                else { list.swipeUp(velocity: .slow) }
            }
            XCTAssertTrue(row.wait(for: \.isHittable, toEqual: true, timeout: 6))
            row.tap()
            if !column { XCTAssertTrue(list.waitForNonExistence(timeout: 6)) }
            let label = web.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "Chapter " + numeral)).firstMatch
            let visible = NSPredicate { _, _ in
                guard label.exists else { return false }
                let y = label.frame.minY
                return y >= contents.frame.maxY && y < app.frame.midY
            }
            let landed = XCTNSPredicateExpectation(predicate: visible, object: label)
            XCTAssertEqual(XCTWaiter.wait(for: [landed], timeout: 8), .completed,
                           "Chapter \(numeral) must land below Contents without a corrective swipe")
        }
        checkChapter(2, "II")
        device.orientation = .landscapeLeft
        checkChapter(3, "III")
        checkChapter(2, "II")
        device.orientation = .portrait
        checkChapter(3, "III")
        device.orientation = .landscapeLeft
        checkChapter(4, "IV")
    }
}
