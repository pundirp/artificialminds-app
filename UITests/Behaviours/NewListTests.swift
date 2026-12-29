import XCTest

/// The website's list is newer than the one the app carries: on the first start of all, and while the reader is in the middle of something.
final class NewListTests: FingerCase {
    override func setUp() { super.setUp(); continueAfterFailure = true }
    private func row(_ id: String) -> XCUIElement { app.buttons["latest-" + id].firstMatch }

    /// On a new device the first start shows the website's newer list as soon as it has come: Home, Latest, the Gallery, the Menu and Search have
    /// what it adds and no longer have what it takes away. So does a start in which the site answers only after a while.
    func testTheFirstStartHasTheWebsitesList() throws {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT"))
        site.serve("b")
        site.holdItsList(for: 0)
        for (when, more) in [("at once", []), ("after a while", ["-uiTestingCutAt", "0", "-uiTestingCutFor", "8"])] {
            launch(.fresh, ["-uiTestingSiteAt", "\(site.port)"] + more)
            goTo("Latest")
            until("Latest has the new essay, with a site that answers \(when)", within: 25) { row("11").exists }
            XCTAssertFalse(row(Essay.likelyStory.id).exists, "Latest no longer has the one taken away, \(when)")
            goTo("Home")
            let card = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label BEGINSWITH %@", site.says("newTitle"))).firstMatch
            XCTAssertTrue(card.exists && !self.card(.likelyStory).exists, "Home has the new card and not the old one, \(when)")
            goTo("Gallery")
            appears(app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "All \(site.says("picturesB")) AI artworks")).firstMatch, "the Gallery's new count, \(when)")
            guard when == "at once" else { continue }
            let list = openMenu()
            loadMoreArticles(in: list)
            XCTAssertTrue(app.buttons["tile-11"].firstMatch.exists && !app.buttons["tile-4"].firstMatch.exists, "the Menu has the new article and not the old one")
            closeMenu()
            searchInFull(for: site.says("word"))
            appears(app.staticTexts["1 result"].firstMatch, "the one result for a word that only the newer site has")
        }
    }

    /// The newer list comes in while the reader is far down a list, in an essay or at a picture. Nothing in sight moves, and back from the essay
    /// the list stands where it was.
    func testANewListMovesNothingUnderTheReader() throws {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT"))
        for (name, prefix) in [("Latest", "latest-"), ("Home", "band-"), ("Gallery", "gallery-loaded-")] {
            site.serve("a")
            launch(.fresh, ["-uiTestingSiteAt", "\(site.port)", "-uiTestingAskAgainAt", "20", Self.namedPictures])
            goTo(name)
            drag(-0.6 * readable.height)
            drag(-0.6 * readable.height)
            settledLook(readable)
            func inSight() -> [String: CGFloat] {
                let part = readable
                return Dictionary(everything().filter { $0.id.hasPrefix(prefix) && part.contains($0.middle) }.map { ($0.label, $0.frame.minY) }, uniquingKeysWith: { a, _ in a })
            }
            let before = inSight(), asked = site.timesAsked("/app.json")
            XCTAssertFalse(before.isEmpty, "\(name) shows something far down")
            site.serve("b")
            until("the app asks the site again", within: 25) { site.timesAsked("/app.json") > asked }
            sleep(2)
            let after = inSight()
            say("\(name): \(before) and then \(after)")
            for (what, y) in before where !what.contains(Essay.likelyStory.title) {
                XCTAssertEqual(after[what] ?? -1, y, accuracy: 2, "\(name): '\(what)' stands where it stood")
            }
        }
    }
}
