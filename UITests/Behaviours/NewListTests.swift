import XCTest

/// The website's list is newer than the one the app carries: on the first start of all, and while the reader is in the middle of something.
final class NewListTests: FingerCase {
    private func row(_ id: String) -> XCUIElement { app.buttons["latest-" + id].firstMatch }

    /// On a new device the first start shows the website's newer list as soon as it has come: Home, Latest, the Gallery, Experiments, the Menu and
    /// Search have what it adds and no longer have what it takes away. So does a start without a connection, once
    /// the site answers, also when its list hangs at first. Then the line that there is no connection is gone too.
    func testTheFirstStartHasTheWebsitesList() throws {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT"))
        site.serve("b")
        site.holdItsList(for: 0)
        for (when, more) in [("at once", []), ("after a while", ["-uiTestingCutAt", "0", "-uiTestingCutFor", "4"])] {
            let hangs = when != "at once", asked = site.timesAsked("/app.json")
            if hangs { site.holdItsList(for: 60) }
            launch(.fresh, ["-uiTestingSiteAt", "\(site.port)"] + more)
            goTo("Latest")
            if hangs {
                until("the app asks for the list, which hangs", within: 20) { site.timesAsked("/app.json") > asked }
                site.holdItsList(for: 0)
            }
            until("Latest has the new essay, with a site that answers \(when)", within: 30) { row("11").exists }
            until("no line says that there is no connection, with a site that answers \(when)", within: 10) { !app.staticTexts["offline-line"].firstMatch.exists }
            XCTAssertFalse(row(Essay.likelyStory.id).exists, "Latest no longer has the one taken away, \(when)")
            goTo("Home")
            let card = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label BEGINSWITH %@", site.says("newTitle"))).firstMatch
            XCTAssertTrue(card.exists && !self.card(.likelyStory).exists, "Home has the new card and not the old one, \(when)")
            goTo("Gallery")
            appears(app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "All \(site.says("picturesB")) AI artworks")).firstMatch, "the Gallery's new count, \(when)")
            guard when == "at once" else { continue }
            goTo("Experiments")
            let renamed = app.buttons["experiment-grammar-trap"].firstMatch
            until("Experiments has the new title, and not '\(renamed.exists ? renamed.label : "nothing")'") { renamed.exists && renamed.label.contains(site.says("experimentTitle")) }
            let list = openMenu()
            loadMoreArticles(in: list)
            XCTAssertTrue(app.buttons["tile-11"].firstMatch.exists && !app.buttons["tile-4"].firstMatch.exists, "the Menu has the new article and not the old one")
            closeMenu()
            searchInFull(for: site.says("word"))
            appears(app.staticTexts["1 result"].firstMatch, "the one result for a word that only the newer site has")
        }
    }

    /// The newer list comes in while the reader is far down a list, or in an essay opened from there. No row in sight moves but those under one that goes, whether the list now
    /// has more over it or less.
    func testANewListMovesNothingUnderTheReader() throws {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT"))
        site.holdItsList(for: 0)
        for (name, prefix, reads) in [("Latest", "latest-", false), ("Latest", "latest-", true), ("Home", "band-", false), ("Gallery", "gallery-loaded-", false)] {
            let place = name + (reads ? ", behind an essay" : "")
            site.serve("a")
            launch(.fresh, ["-uiTestingSiteAt", "\(site.port)", "-uiTestingAskAgainAt", "20", "-uiTestingForce", "ASKONTHEWAY", Self.namedPictures])
            goTo(name)
            drag(-0.6 * readable.height)
            drag(-0.6 * readable.height)
            settledLook(readable)
            // Home's bands are numbered, and those after one that went have other numbers: there the title says which it is.
            func inSight() -> [String: CGFloat] {
                let part = readable
                return Dictionary(everything().filter { $0.id.hasPrefix(prefix) && part.contains($0.middle) }.map { (name == "Home" ? $0.label : $0.id, $0.frame.minY) },
                                  uniquingKeysWith: { a, _ in a })
            }
            if name == "Latest", !reads { sleep(18) }       // SCRATCH: a slow Mac
            let before = inSight(), asked = site.timesAsked("/app.json")
            XCTAssertFalse(before.isEmpty, "\(place): something far down is in sight")
            site.serve("b")
            // Not the Gallery, which is a tab, nor the essay that goes.
            if reads {
                guard let id = before.keys.sorted().first(where: { !["latest-1", "latest-" + Essay.likelyStory.id].contains($0) && isInReach(app.buttons[$0].firstMatch) }) else {
                    return XCTFail("\(place): no essay of the list is in reach")
                }
                tap(app.buttons[id].firstMatch, "\(id) in Latest")
                articleShown("the essay of \(id)")
            }
            until("\(place): the app asks the site again", within: 25) { site.timesAsked("/app.json") > asked }
            sleep(2)
            if reads { leaveTheReader() }
            let after = inSight()
            say("\(place): \(before) and then \(after)")
            // On an iPad and a folded Duo the card that goes is itself in sight on Home: the cards over it stand, and those under it close up by
            // its height.
            let gone = name == "Home" ? before[Essay.likelyStory.title] ?? .infinity : .infinity
            let high = (before.values.filter { $0 > gone + 1 }.min() ?? gone) - gone
            for (what, y) in before where what != "latest-" + Essay.likelyStory.id && what != Essay.likelyStory.title {
                XCTAssertEqual(after[what] ?? -1, y > gone ? y - high : y, accuracy: 2, "\(place): '\(what)' stands where it should, it stood at \(y)")
            }
            guard name == "Latest" else { continue }
            tap(tab(name), "the Latest tab once more")
            until("\(place): the new essay is at its top") { isInReach(row("11")) }
            guard !reads else { continue }
            // Another list comes in while Latest is on its way to its top: it gets there all the same.
            drag(-0.6 * readable.height)
            drag(-0.6 * readable.height)
            site.serve("a")
            tap(tab(name), "the Latest tab, from far down")
            until("the list that came in on the way is there") { !row("11").exists }
            until("and Latest has come to its top") { isInReach(row(Essay.law.id)) }
        }
    }
}
