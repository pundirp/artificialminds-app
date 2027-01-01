import XCTest

/// What the app hands to the phone: the widget, and the phone's own search.
final class SystemTests: FingerCase {
    /// The widget has its poster in each size from the app's bundle alone, with nothing kept and nothing fetched. It is of the
    /// picture that the Gallery calls today's, its address leads to that picture, tomorrow has another, and a picture that has no
    /// poster yet gives way to tomorrow's. On the day the first widget is added it shows Before It Falls, and so does the Gallery.
    func testTheWidgetHasItsPictureFromTheBundle() {
        launch(.keeping, ["-uiTestingWidgets"])
        let told = app.staticTexts["widget-bundle-only"].firstMatch
        until("the widget is read", within: 60) { told.exists && told.label != "not read" }
        sleep(3)
        XCTFail("scratch: the picture of the widgets is kept")
        return
        var says: [String: String] = [:]
        for line in told.label.components(separatedBy: "\n") {
            let parts = line.components(separatedBy: ": ")
            says[parts[0]] = parts.dropFirst().joined(separator: ": ")
        }
        say("the widget: \(says)")
        let today = (says["small"] ?? "").replacingOccurrences(of: "picture ", with: ""), tomorrow = says["tomorrow"] ?? ""
        XCTAssertFalse(today.isEmpty || today == "no picture", "the small widget has a poster: \(told.label)")
        for size in ["small", "medium", "large"] + (isPad ? ["wide"] : []) {
            XCTAssertEqual(says[size], "picture " + today, "the \(size) widget has its poster of today's picture")
            let tile = any("widget-" + size)
            XCTAssertTrue(tile.exists, "the \(size) widget is drawn")
            XCTAssertEqual(tile.label, "Today's picture: " + today, "VoiceOver hears the picture's title on the \(size) widget")
        }
        XCTAssertFalse(tomorrow.isEmpty || tomorrow == today, "tomorrow has another picture: \(tomorrow)")
        XCTAssertEqual(says["without its poster"], tomorrow, "a picture without a poster gives way to the next one")

        let begins = "Before It Falls"
        XCTAssertEqual(says["first day"], begins, "the widget's first day")
        XCTAssertEqual(says["second day"], tomorrow == begins ? today : tomorrow, "the second day has the shared order's picture, or the one that the first day pushed aside")
        XCTAssertNotEqual(says["second day"], begins, "the first day's picture does not come twice")
        XCTAssertEqual(Set((says["in the list"] ?? "").components(separatedBy: ", ")), [begins], "the list where people add widgets, in each size")
        // On a clear or tinted Home Screen the words are a picture, and a picture cuts what does not fit: every title at 18 widget sizes.
        XCTAssertTrue((says["words"] ?? "").hasPrefix("0 missed, 0 cut, 0 off the poster"), "every title is whole on a clear Home Screen: \(says["words"] ?? "")")
        launch(.keeping)
        goTo("Gallery")
        appears(app.buttons["gallery-today"].firstMatch, "today's picture in the Gallery on the widget's first day")
        XCTAssertEqual(app.buttons["gallery-today"].firstMatch.label, "Today's picture: " + begins, "the Gallery begins with the widget")

        launch(at: says["address"])
        appears(any("viewer-title"), "the picture that a tap on the widget opens", within: 30)
        XCTAssertEqual(pictureName, today, "a tap on the widget opens its picture")

        launch()
        goTo("Gallery")
        let shown = app.buttons["gallery-today"].firstMatch
        appears(shown, "today's picture in the Gallery")
        XCTAssertEqual(shown.label, "Today's picture: " + today, "the app and the widget show the same picture")
    }

    /// The phone's own index holds the essays under their titles: the app asks it for a word of one.
    func testThePhonesSearchHoldsTheEssays() {
        launch()
        let told = app.staticTexts.matching(NSPredicate(format: "identifier == 'app-trace' AND label CONTAINS 'spotlight query'")).firstMatch
        appears(told, "the phone's answer", within: 45)
        let line = told.label.components(separatedBy: "\n").last { $0.contains("spotlight query") } ?? ""
        XCTAssertTrue(line.contains("Who Killed Aldous Finch?"), "the index answers with the essay: \(line)")
    }
}
