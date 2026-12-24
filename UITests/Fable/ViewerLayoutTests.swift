import XCTest
import UIKit

/// The picture viewer as the owner asked for it on 22 December 2026: the advance row at the bottom of the screen, the
/// title and the note above it at the full width of the text column, nothing that scrolls inside itself. Every measure
/// is printed as a `VW|` line and every screen kept. All launches are offline.
@MainActor
final class ViewerLayoutTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }
    override func tearDown() async throws { XCUIDevice.shared.orientation = .portrait }

    // MARK: Helpers

    private var device: String {
        ProcessInfo.processInfo.environment["AM_DEVICE"] ?? (UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone")
    }
    private var window: CGRect { app.windows.firstMatch.frame }
    private func log(_ text: String) { print("VW|\(device)|\(text)") }
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(device)-VW-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }
    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    private var arrows: [XCUIElement] {
        app.buttons.matching(NSPredicate(format: "label MATCHES '(Previous|Next) picture, .*'")).allElementsBoundByIndex.sorted { $0.frame.midX < $1.frame.midX }
    }
    private var count: XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES[c] %@", "^[0-9]+,? +of [0-9]+$")).firstMatch
    }
    private var number: Int { Int(count.label.prefix { $0.isNumber }) ?? -1 }
    private func picture() -> XCUIElement? {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
            .allElementsBoundByIndex.first { $0.frame.midX > window.minX && $0.frame.midX < window.maxX && $0.frame.width > 10 }
    }

    /// Opens a picture from its tile in the grid, by a finger.
    private func open(_ title: String, _ size: String? = nil) {
        XCUIDevice.shared.orientation = .portrait
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingForgetPlace", "-introDismissed", "YES", "-latestLastVisit", ""]
            + (size.map { ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + $0] } ?? [])
        app.launch()
        let inBar = app.tabBars.buttons["Gallery"].firstMatch
        let gallery = inBar.waitForExistence(timeout: 30) ? inBar : app.buttons["Gallery"].firstMatch
        gallery.tap()
        let tile = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != 'gallery-today'", title)).firstMatch
        XCTAssertTrue(app.buttons["gallery-today"].firstMatch.waitForExistence(timeout: 10))
        for _ in 0..<70 where !(tile.exists && tile.isHittable && tile.frame.midY < window.maxY - 110) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)), withVelocity: .default, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(tile.isHittable, "the tile of \(title)")
        tile.tap()
        XCTAssertTrue(any("viewer-close").waitForExistence(timeout: 10), "the viewer")
        sleep(2)
        XCTAssertTrue(any("viewer-title").label.contains(title), any("viewer-title").label)
    }

    /// The advance row at the foot of the screen, and the words above it on the text column.
    private func check(_ tag: String, note expected: Bool, sideways: Bool = false) {
        let w = window
        let a = arrows, c = count.frame, title = any("viewer-title").frame, more = app.buttons["More"].firstMatch.frame
        XCTAssertEqual(a.count, 2, "\(tag): two arrows")
        guard a.count == 2, let pic = picture()?.frame else { return XCTFail("\(tag): no row or picture") }
        let left = a[0].frame, right = a[1].frame
        log("\(tag) window \(w) picture \(pic) title \(title) more \(more) back \(left) count \(c) next \(right)")
        for f in [left, right] {
            XCTAssertLessThanOrEqual(f.maxY, w.maxY, "\(tag): on the screen")
            XCTAssertGreaterThan(f.maxY, w.maxY - 60, "\(tag): at the bottom of the screen")
            XCTAssertGreaterThanOrEqual(f.height, 44); XCTAssertGreaterThanOrEqual(f.width, 44)
        }
        XCTAssertEqual(left.midY, right.midY, accuracy: 0.5)
        XCTAssertEqual(c.midY, left.midY, accuracy: 6, "\(tag): the count on the arrows' row")
        XCTAssertEqual(c.midX, (left.minX + right.maxX) / 2, accuracy: 2, "\(tag): the count in the middle")
        XCTAssertTrue(a.allSatisfy(\.isHittable))
        if !sideways {
            let column = min(w.width - 24, 640)
            XCTAssertEqual(left.minX, w.midX - column / 2, accuracy: 1); XCTAssertEqual(right.maxX, w.midX + column / 2, accuracy: 1)
            XCTAssertEqual(title.minX, left.minX, accuracy: 1, "\(tag): the title on the column's left edge")
            XCTAssertEqual(more.maxX, right.maxX, accuracy: 1, "\(tag): the dots on its right edge")
            XCTAssertGreaterThanOrEqual(title.minY, pic.maxY - 0.5, "\(tag): the title under the picture")
        }
        XCTAssertFalse(pic.intersects(more), "\(tag): no control on the picture")
        let note = any("viewer-note")
        XCTAssertEqual(note.exists, expected, "\(tag): note")
        if expected, note.exists {
            log("\(tag) note \(note.frame) letters \(note.label.count)")
            XCTAssertGreaterThanOrEqual(note.frame.minY, title.maxY - 0.5, "\(tag): the note under the title")
            XCTAssertEqual(note.frame.minX, title.minX, accuracy: 1)
            if note.label.count > 200 { XCTAssertGreaterThan(note.frame.width, (right.maxX - left.minX) * 0.85, "\(tag): the note as wide as the column") }
        }
        XCTAssertEqual(app.scrollBars.allElementsBoundByIndex.filter { $0.isHittable }.count, 0, "\(tag): no scroll bar")
    }

    /// Scrolls the page by a finger until the note ends above the advance row. The row and the note's height stay.
    private func readToTheEnd(_ tag: String) {
        let note = any("viewer-note"), row = arrows[0].frame.minY, height = note.frame.height, from = note.frame
        var pulls = 0
        while note.frame.maxY > row - 8, pulls < 40 {
            let x = note.frame.midX / window.width
            let s = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.7))
            s.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.35)), withVelocity: .default, thenHoldForDuration: 0.2)
            usleep(600_000)
            pulls += 1
        }
        shot("\(tag)-end")
        log("\(tag) read to the end in \(pulls) pulls, note \(from) to \(note.frame), row at \(row)")
        XCTAssertLessThanOrEqual(note.frame.maxY, row, "\(tag): the note's last line shows over the row")
        XCTAssertEqual(note.frame.height, height, accuracy: 0.5, "\(tag): the note is laid out whole")
        XCTAssertEqual(arrows[0].frame.minY, row, accuracy: 0.5, "\(tag): the row stays")
    }

    // MARK: Tests

    /// The longest note of the collection, under a wide picture; next, previous, swipe; the note closes on another picture.
    func testRowAtTheBottomAndLongestNote() {
        open("Empty, All Three")
        check("wide", note: false)
        shot("wide-closed")
        let before = picture()!.frame, row = arrows.map(\.frame), here = number
        any("viewer-about").tap()
        sleep(1)
        shot("wide-longest-note")
        check("wide-note", note: true)
        // On a short phone the picture and its words move up together, just enough for the note's last line (23 December 2026).
        let after = picture()!.frame, up = before.minY - after.minY
        XCTAssertEqual(after.size, before.size, "the picture keeps its size when the note opens")
        XCTAssertGreaterThanOrEqual(up, 0)
        if up > 0 { XCTAssertEqual(any("viewer-note").frame.maxY, row[0].minY - 12, accuracy: 16, "it moves no further than the note needs") }
        XCTAssertEqual(arrows.map(\.frame), row)
        readToTheEnd("wide-note")
        arrows[1].tap(); sleep(2)
        XCTAssertEqual(number, here + 1, "next")
        XCTAssertFalse(any("viewer-note").exists)
        check("next", note: false)
        XCTAssertEqual(arrows.map(\.frame), row, "the row in one place")
        arrows[0].tap(); sleep(2)
        XCTAssertEqual(number, here, "previous")
        XCTAssertEqual(picture()!.frame, before, "the page is at its top again")
        picture()!.swipeLeft(); sleep(2)
        XCTAssertEqual(number, here + 1, "a swipe goes on")
        picture()!.swipeRight(); sleep(2)
        XCTAssertEqual(number, here, "a swipe goes back")
        any("viewer-about").tap(); sleep(1)
        XCTAssertTrue(any("viewer-note").exists)
        any("viewer-about").tap(); sleep(1)
        XCTAssertFalse(any("viewer-note").exists, "i closes the note")
        any("viewer-close").tap()
        XCTAssertTrue(any("viewer-close").waitForNonExistence(timeout: 6))
    }

    /// A tall picture with a long note.
    func testTallPicture() {
        open("The Black Meridian")
        check("tall", note: false); shot("tall-closed")
        any("viewer-about").tap(); sleep(1)
        check("tall-note", note: true); shot("tall-note")
        readToTheEnd("tall-note")
    }

    /// A picture with no note: no "i", no empty text; the dots keep their place.
    func testNoNote() {
        open("The Twelve Wells")
        check("no-note", note: false); shot("no-note")
        XCTAssertFalse(any("viewer-about").exists)
        let more = app.buttons["More"].firstMatch.frame
        arrows[1].tap(); sleep(2)
        for _ in 0..<6 where !any("viewer-about").exists { arrows[1].tap(); sleep(2) }
        XCTAssertEqual(app.buttons["More"].firstMatch.frame, more)
    }

    /// The largest text size: the page scrolls, the row stays, the last line shows. A pull down on the picture closes the
    /// viewer at the page's top alone.
    func testLargestText() {
        open("Empty, All Three", "AccessibilityXXXL")
        shot("largest-closed")
        any("viewer-about").tap(); sleep(1)
        shot("largest-note")
        XCTAssertEqual(arrows.count, 2)
        XCTAssertGreaterThan(arrows[0].frame.maxY, window.maxY - 60)
        XCTAssertFalse(arrows[0].frame.intersects(count.frame)); XCTAssertFalse(arrows[1].frame.intersects(count.frame))
        log("largest title \(any("viewer-title").frame) note \(any("viewer-note").frame)")
        XCTAssertLessThanOrEqual(any("viewer-title").frame.maxX, window.maxX - 11)
        XCTAssertLessThan(any("viewer-note").frame.minY, arrows[0].frame.minY - 60, "the i brings the note into sight")
        readToTheEnd("largest-note")
        for _ in 0..<25 where (picture()?.frame.minY ?? -999) < 40 { app.swipeDown(velocity: .slow) }
        XCTAssertTrue(any("viewer-close").exists, "scrolling back up does not close the viewer")
        sleep(1)
        shot("largest-back-at-top")
        let p = picture()!.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        p.press(forDuration: 0.05, thenDragTo: p.withOffset(CGVector(dx: 0, dy: 260)))
        XCTAssertTrue(any("viewer-close").waitForNonExistence(timeout: 6), "a pull down closes")
    }

    /// The middle sizes at which the viewer's text grew before.
    func testExtraExtraLargeText() {
        open("Empty, All Three", "XXL")
        any("viewer-about").tap(); sleep(1)
        check("xxl-note", note: true); shot("xxl-note")
        readToTheEnd("xxl-note")
    }

    /// Double tap, pinch and pull down at the ordinary size.
    func testZoomAndPull() {
        open("Empty, All Three")
        let pic = picture()!, before = pic.frame
        pic.doubleTap(); sleep(1)
        shot("zoomed")
        XCTAssertGreaterThan(pic.frame.width, before.width * 1.5)
        pic.doubleTap(); sleep(1)
        XCTAssertEqual(pic.frame.width, before.width, accuracy: 1)
        pic.pinch(withScale: 3, velocity: 2); sleep(1)
        XCTAssertGreaterThan(pic.frame.width, before.width * 1.3)
        pic.doubleTap(); sleep(1)
        XCTAssertEqual(pic.frame, before)
        let p = pic.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        p.press(forDuration: 0.05, thenDragTo: p.withOffset(CGVector(dx: 0, dy: 260)))
        XCTAssertTrue(any("viewer-close").waitForNonExistence(timeout: 6), "a pull down closes")
    }

    /// On its side: under the picture on an iPad, in a column beside it on a phone.
    func testLandscape() {
        open("The Black Meridian")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        let beside = window.height < 600
        any("viewer-about").tap(); sleep(1)
        check("landscape-note", note: true, sideways: beside); shot("landscape-note")
        readToTheEnd("landscape-note")
        arrows[1].tap(); sleep(2)
        shot("landscape-next")
        open("The Black Meridian", "AccessibilityXXXL")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        any("viewer-about").tap(); sleep(1)
        shot("landscape-largest")
        XCTAssertEqual(arrows.count, 2)
        XCTAssertFalse(arrows[0].frame.intersects(count.frame)); XCTAssertFalse(arrows[1].frame.intersects(count.frame))
        readToTheEnd("landscape-largest")
    }
}
