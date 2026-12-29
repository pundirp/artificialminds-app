import XCTest

/// Scratch, never merge.
final class ProbeTests: FingerCase {
    private func probe(_ what: String) {
        sleep(1)
        let t = any("app-trace-probe")
        say("PROBE \(what)")
        for l in (t.exists ? t.label : "none").components(separatedBy: "\n").suffix(26) { say("PROBE   \(l.prefix(200))") }
    }
    private func stand(_ prefix: String, _ what: String) {
        settledLook(readable)
        let all = everything().filter { $0.id.hasPrefix(prefix) && $0.frame.maxY > readable.minY && $0.frame.minY < readable.maxY }.sorted { $0.frame.minY < $1.frame.minY }
        say("STAND \(what): \(all.prefix(3).map { "\($0.id) at \(Int($0.frame.minY))" }) in \(readable)")
    }
    private func keep(_ what: String) {
        let a = XCTAttachment(image: XCUIScreen.main.screenshot().image, quality: .medium); a.name = what; a.lifetime = .keepAlways; add(a)
    }

    private func clock(_ name: String, _ prefix: String, open: () -> Void) {
        launch(.keeping, [Self.namedPictures])
        goTo(name)
        stand(prefix, "at first")
        flick(); flick()
        stand(prefix, "after flicks")
        tapTheClock()
        sleep(2)
        stand(prefix, "after the clock"); probe("after the clock")
        open()
        stand(prefix, "after opening and back"); probe("after opening and back")
        goTo("Home"); goTo(name)
        sleep(1)
        stand(prefix, "after Home and back")
        turn(.landscapeLeft); stand(prefix, "turned"); turn(.portrait)
        stand(prefix, "after a turn there and back"); probe("after a turn")
        ToolWaits.on()
        quitAndComeBack([Self.namedPictures])
        until("\(name) is back", within: 12) { tab(name).exists && tab(name).isSelected }
        sleep(3)
        stand(prefix, "after a quit")
    }

    func testP1Latest() {
        clock("Latest", "latest-") {
            guard let first = everything().first(where: { $0.id.hasPrefix("latest-") && readable.contains($0.middle) }) else { return say("STAND none") }
            tap(app.buttons[first.id].firstMatch, "the first row"); articleShown("the first"); sleep(1); leaveTheReader()
        }
    }
    func testP2Gallery() {
        clock("Gallery", "gallery-") {
            let t = app.buttons["gallery-today"].firstMatch
            guard isInReach(t) else { return say("STAND no today") }
            tap(t, "today"); appears(any("viewer-title"), "the picture"); sleep(1); closeThePicture()
        }
    }
    func testP3Experiments() {
        clock("Experiments", "experiment-") {
            guard let first = everything().first(where: { $0.id.hasPrefix("experiment-") && readable.contains($0.middle) }) else { return say("STAND none") }
            tap(app.buttons[first.id].firstMatch, "the first row"); appears(app.buttons["Close"].firstMatch, "Close"); sleep(3); tap(app.buttons["Close"].firstMatch, "Close"); goes(app.readerLogo, "it")
        }
    }

    func testP4Row() {
        let id = "where-the-light-begins", row = app.buttons["experiment-" + id].firstMatch
        launch(textSize: "AccessibilityXXXL")
        openExperiment(id)
        probe("opened")
        turn(.landscapeRight)
        probe("turned")
        let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS[c] 'From the essay'")).firstMatch
        bring(link, "From the essay"); tap(link, "From the essay"); pageShown(.searchMe)
        probe("in the essay")
        leaveTheReader()
        probe("back")
        sleep(3)
        say("PROBE the row at \(row.frame) in \(readable)")
        probe("later"); keep("row")
        XCTFail("the pictures are kept")
    }

    func testP5Turn() {
        ToolWaits.off()
        launch(.fresh, ["-uiTestingJuggleAt", "300"])
        let logo = app.buttons["bar-title"].firstMatch
        for side in [UIDeviceOrientation.landscapeLeft, .portrait] {
            tap(logo, "the logo"); sleep(1)
            let film = watching(after: 2) { XCUIDevice.shared.orientation = side }
            say("PROBE film \(film.count)")
            for (n, i) in film.enumerated() where n < 40 {
                let k = i.size.width / CGFloat(i.cgImage!.width), w = min(i.size.width, i.size.height)
                guard let c = i.cgImage?.cropping(to: CGRect(x: 0, y: 0, width: min(i.size.width, w * 1.8) / k, height: 160 / k)) else { continue }
                let a = XCTAttachment(image: UIImage(cgImage: c), quality: .medium); a.name = String(format: "turn-%d-%02d", side.rawValue, n); a.lifetime = .keepAlways; add(a)
            }
            sleep(1); knownWindow = nil
        }
        XCTFail("the pictures are kept")
    }

    func testP6Gone() throws {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT"))
        let start = ["-uiTestingSiteAt", "\(site.port)"], own = ["AM_SITE_TEST_ID": UUID().uuidString]
        site.holdItsList(for: 0); site.serve("a")
        launch(.keeping, start, environment: own)
        openEssay(.likelyStory)
        read(for: 8)
        keep("before"); probe("before")
        let mark = whereTheReaderStands()
        sleep(3); XCUIDevice.shared.press(.home); sleep(1); app.terminate()
        site.serve("b"); site.holdItsList(for: 5)
        launch(.comingBack, start, environment: own)
        articleShown("the essay, after a quit", within: Self.patienceAtStart)
        say("PROBE asked \(site.timesAsked("/app.json"))"); keep("back")
        sleep(9)
        keep("gone"); say("PROBE ink \(look(pagePart).ink) is the page \(isPage(.likelyStory)) mark \(mark?.label ?? "-") logo \(app.readerLogo.exists)")
        for l in any("reader-trace-tail").label.components(separatedBy: "\n").suffix(15) { say("PROBE   \(l.prefix(160))") }
        if isInReach(app.readerLogo) { leaveTheReader() }
        keep("left")
        site.holdItsList(for: 0); site.serve("b")
        XCTFail("the pictures are kept")
    }
}
