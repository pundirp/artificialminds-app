import XCTest

/// The website's own visit counter inside the app's reader. A test build sends nothing: with the switch on it builds each count, writes it down and
/// drops it.
final class VisitCountTests: FingerCase {
    private static let counting = ["-flag.countVisits", "YES"]
    private var told: [String] { any("count-trace").exists ? any("count-trace").label.components(separatedBy: "\n") : [] }
    private var counts: [String] { Array(told.dropFirst()) }

    /// A test build stops the counter: its script is never served, no count is built, and the label it would give names this app, the kind of device and the
    /// simulator. With counting switched on too, Send a message opens nothing outside the app.
    func testATestBuildSendsNothing() {
        launch(page: "about/about.html")
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'finished:'")).firstMatch
        appears(shown, "About's own word of its counter", within: 30)
        let line = shown.label.components(separatedBy: "\n").first { $0.contains("finished:") && $0.contains("about.html") } ?? ""
        sleep(3)
        XCTAssertTrue(line.contains("no_onload: true") && line.contains("counter: undefined"), "the counter never ran: \(line)")
        XCTAssertTrue((told.first ?? "").hasPrefix("counts: 0 | count.js served: 0 | mode: off |"), "no script was served and no count built: \(told.first ?? "nothing")")
        XCTAssertTrue((told.first ?? "").hasSuffix("rule lists: dryRun ok, off ok, on ok"), "the rules hold in every mode")
        let label = line.components(separatedBy: "referrer: ").last ?? ""
        XCTAssertTrue(label.hasPrefix(isPad ? "Artificial Minds iPad App " : "Artificial Minds iPhone") && label.hasSuffix(", simulator"), "the label: \(label)")

        launch(.fresh, Self.counting)
        let list = openSettings(), message = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Send a message'")).firstMatch
        bring(message, "Send a message in Settings", in: list)
        tap(message, "Send a message in Settings")
        let address = app.staticTexts.matching(NSPredicate(format: "identifier == 'settings-trace' AND label CONTAINS 'send a message: not opened, openMessageForm off'")).firstMatch
        appears(address, "the app's word that it opened nothing")
        XCTAssertTrue(address.label.contains(Self.site + "about/about.html#write-h"), "it would open the form on About: \(address.label)")
        XCTAssertNotEqual(XCUIApplication(bundleIdentifier: "com.apple.mobilesafari").state, .runningForeground, "the browser stays closed")
    }

    /// With counting on, each page that opens is one count with its own path. A jump, Back and Close count nothing.
    func testOnePageIsOneCount() {
        launch(.fresh, Self.counting)
        sleep(5)                             // the spare web views load their blank page meanwhile
        XCTAssertEqual(counts, [], "nothing counts before a page is shown")
        func count(_ number: Int, _ path: String, _ when: String, line: UInt = #line) {
            until("\(number) counts \(when): \(counts)", within: 20, line: line) { counts.count >= number }
            sleep(3)                         // a second count of the same page would come now
            XCTAssertEqual(counts.count, number, "\(when): one count for one page: \(counts)", line: line)
            XCTAssertTrue(counts.last?.contains("p=/" + path) == true, "\(when): it is the count of \(path): \(counts.last ?? "none")", line: line)
        }
        openEssay(.searchMe)
        count(1, Essay.searchMe.path, "after an essay")
        goToChapter("ch1")
        count(1, Essay.searchMe.path, "after a jump")
        // The highest of its links: the card in the row under the essay's Contents, right over the first chapter.
        guard let link = highestLink("Where the Light Begins") else { return XCTFail("the essay has no card of its experiment") }
        bring(link, "the essay's card of its experiment")
        tap(link, "the essay's card of its experiment")
        count(2, "can-artificial-minds-feel/c08-where-light-begins.html", "after an experiment")
        tap(inFront(buttons("Close")), "Close")
        until("the essay is in front again") { isInReach(link) }
        openFromTheMenu(.law)
        count(3, Essay.law.path, "after a second essay")
        goBack()
        leaveTheReader()
        count(3, Essay.law.path, "after two steps back")
        XCTAssertTrue(counts.allSatisfy { $0.hasPrefix("count dropped (dry run)") && $0.contains("Artificial Minds ") && $0.contains(", simulator") && $0.contains("b=0") }, "each was built, labelled and dropped: \(counts)")
    }
}
