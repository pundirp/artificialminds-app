import XCTest

/// What the app hands to the phone: the widget, and the phone's own search.
final class SystemTests: FingerCase {
    /// The widget has today's picture from the app's bundle alone, with nothing kept and nothing fetched.
    func testTheWidgetHasItsPictureFromTheBundle() {
        launch(.fresh, ["-uiTestingWidgets"])
        let told = app.staticTexts["widget-bundle-only"].firstMatch
        appears(told, "what the widget draws with the bundle alone", within: 30)
        until("the widget has a picture: \(told.label)") { told.label.contains("picture ") }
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
