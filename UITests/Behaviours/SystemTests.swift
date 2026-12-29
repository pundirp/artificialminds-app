import XCTest

/// What the app hands to the phone: the widget, and the phone's own search.
final class SystemTests: FingerCase {
    /// The widget has its poster in each size from the app's bundle alone, with nothing kept and nothing fetched. It is of the
    /// picture that the Gallery calls today's, its address leads to that picture, tomorrow has another, and a picture that has no
    /// poster yet gives way to tomorrow's.
    func testTheWidgetHasItsPictureFromTheBundle() {
        launch(.fresh, ["-uiTestingWidgets"])
        let told = app.staticTexts["widget-bundle-only"].firstMatch
        until("the widget is read", within: 30) { told.exists && told.label != "not read" }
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
