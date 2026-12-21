import XCTest
import UIKit

/// Step 4, the shell fixer (branch fix/step4-shell): proofs for F1, F3, F13, F16, F17, F18, F20, F21 and F22 of
/// REPORT-step4.md. Every measurement is attached and also printed as one `S4SHELL|` line, so the job log carries it.
/// `-uiTestingOld F1,F21` runs those fixes as they were before (Debug builds only): the tests named `...Before` record
/// the old behaviour in the same run and assert nothing.
final class Step4ShellFixTests: XCTestCase {
    var app: XCUIApplication!
    static let base = ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    // MARK: Helpers

    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }

    private func log(_ name: String, _ text: String) {
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) { print("S4SHELL|\(device)|\(name)|\(line)") }
        let t = XCTAttachment(string: text)
        t.name = "\(device)-S4S-\(name)"
        t.lifetime = .keepAlways
        add(t)
    }

    private func shot(_ name: String, _ image: XCUIScreenshot? = nil) {
        let a = XCTAttachment(screenshot: image ?? XCUIScreen.main.screenshot())
        a.name = "\(device)-S4S-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func launch(_ args: [String], waitHome: Bool = true) {
        app.launchArguments = args
        app.launch()
        if waitHome { XCTAssertTrue(tab("Home").waitForExistence(timeout: 60), "the tabs are up") }
    }

    /// The app quit and opened again. Home is not waited for: a screen reopened over the tabs hides them.
    private func relaunch(_ args: [String]) {
        app.terminate()
        sleep(2)
        app = XCUIApplication()
        launch(args, waitHome: false)
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private var screenWidth: CGFloat { app.windows.firstMatch.frame.width }

    /// The tab, at its top: a tab restored after a quit (-uiTestingRestore) comes back scrolled, and a second tap on
    /// the tab shown takes it to its top (A09).
    private func tabAtTop(_ name: String) {
        tab(name).tap()
        sleep(1)
        tab(name).tap()
        sleep(1)
    }

    /// Measurements that assert nothing (the audits, the old behaviour) run only when asked: `TEST_RUNNER_AM_DIAG=1`.
    private func diagnosticsOnly() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["AM_DIAG"] == "1", "diagnostics: run with TEST_RUNNER_AM_DIAG=1")
    }

    private func openFromLatest(_ title: String) -> Bool {
        tabAtTop("Latest")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        if !row.waitForExistence(timeout: 6) || !row.isHittable {
            for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        guard row.exists, row.isHittable else { return false }
        row.tap()
        return true
    }

    private func shownPicture() -> XCUIElement? {
        let screen = app.windows.firstMatch.frame
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
        for k in 0..<min(all.count, 6) {
            let e = all.element(boundBy: k)
            if e.frame.width > 10, e.frame.midX > screen.minX, e.frame.midX < screen.maxX { return e }
        }
        return nil
    }

    private func openTodaysPicture() -> Bool {
        tabAtTop("Gallery")
        sleep(2)
        let today = app.buttons["gallery-today"].firstMatch
        guard today.waitForExistence(timeout: 10) else { return false }
        today.tap()
        return any("viewer-close").waitForExistence(timeout: 15)
    }

    // MARK: F1: a search result hands over to the reader with nothing of the tab under the search between

    func testF1SearchLandingShowsNoTabUnder() { searchLanding(old: false) }
    func testF1SearchLandingBefore() throws { try diagnosticsOnly(); searchLanding(old: true) }

    private func searchLanding(old: Bool) {
        let tag = old ? "F1-before" : "F1"
        launch(Self.base + (old ? ["-uiTestingOld", "F1"] : []))
        // The gallery is under the search: its pictures make it easy to tell from the search, the paper and the reader.
        tab("Gallery").tap()
        sleep(5)
        let w = screenWidth
        let ref = Grid.of(XCUIScreen.main.screenshot().image, pointsWide: w)
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "the search field")
        field.tap()
        field.typeText("toddler\n")
        let row = app.buttons["search-row"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 15), "a result line")
        sleep(1)
        let up = Grid.of(XCUIScreen.main.screenshot().image, pointsWide: w)
        var frames: [(Double, XCUIScreenshot)] = []
        let t0 = Date()
        row.tap()
        while Date().timeIntervalSince(t0) < 3.6 { frames.append((Date().timeIntervalSince(t0), XCUIScreen.main.screenshot())) }
        let opened = app.buttons["Back"].firstMatch.waitForExistence(timeout: 30)
        var lines = ["reference: the gallery; a frame matches it where the gallery's dark cells are still there",
                     String(format: "search up before the tap: match %.2f", up.match(ref))]
        var worst = 0.0
        for (k, f) in frames.enumerated() {
            let g = Grid.of(f.1.image, pointsWide: w)
            let m = g.match(ref)
            worst = max(worst, m)
            lines.append(String(format: "%.2f s: match %.2f, ink %.2f, black %.2f", f.0, m, g.ink, g.black))
            if k < 14 { shot(String(format: "%@-frame-%02d", tag, k), f.1) }
        }
        lines.append(String(format: "worst match %.2f; reader opened: %@", worst, opened ? "yes" : "no"))
        log(tag, lines.joined(separator: "\n"))
        XCTAssertTrue(opened, "the reader opens")
        if !old { XCTAssertLessThan(worst, 0.6, "no frame shows the gallery under the search") }
        if opened { app.buttons["Back"].firstMatch.tap(); sleep(2) }
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
    }

    // MARK: F3: "No connection" stays when the site does not answer

    func testF3OfflineLineWhenTheSiteIsDown() {
        launch(Self.base + ["-uiTestingSiteDown", "-uiTestingFreshFolder"])
        let line = app.staticTexts["No connection. What is kept still opens."].firstMatch
        var seen: [String] = []
        sleep(3)
        for t in ["Home", "Latest", "Gallery", "Experiments"] {
            tab(t).tap()
            sleep(2)
            seen.append("\(t) at once: \(line.exists)")
            XCTAssertTrue(line.exists, "the offline line on \(t)")
        }
        // The system's path reports again while the app runs; the line must stay.
        sleep(12)
        tab("Home").tap()
        sleep(2)
        seen.append("Home after 15 s: \(line.exists)")
        XCTAssertTrue(line.exists, "the offline line stays")
        shot("F3-home-site-down")
        log("F3", seen.joined(separator: "\n"))
    }

    // MARK: F20: Try again on the first visit shows that it tries

    func testF20TryAgainShowsThatItTries() {
        // A first launch with nothing bundled: the site has no app.json in 1.0 (404), so the first-visit screen shows.
        launch(["-uiTesting", "-uiTestingFirstLaunch"], waitHome: false)
        let again = app.buttons["Try again"].firstMatch
        XCTAssertTrue(again.waitForExistence(timeout: 40), "the first-visit screen")
        shot("F20-first-visit")
        again.tap()
        // The tap returns only once the app is idle again, after the spinner (0.8 s at least; the 404 is quick): the
        // app's trace says when the spinner came and how long it stayed.
        let back = again.waitForExistence(timeout: 40)
        shot("F20-after")
        let t = app.staticTexts["app-trace"].firstMatch
        let trace = t.exists ? t.label : ""
        let lines = trace.split(separator: "\n").map(String.init).filter { $0.contains("first visit") }
        log("F20", "Try again back: \(back)\n" + lines.joined(separator: "\n"))
        XCTAssertTrue(lines.contains { $0.contains("first visit: trying") }, "the spinner came")
        XCTAssertTrue(lines.contains { $0.contains("first visit: tried for") }, "and went when the try ended")
        XCTAssertTrue(back, "Try again comes back when the try ends")
    }

    // MARK: F21: the viewer shows a picture at once, while the large one is still on its way

    func testF21ViewerPictureAtOnce() { viewerAtOnce(old: false) }
    func testF21ViewerPictureBefore() throws { try diagnosticsOnly(); viewerAtOnce(old: true) }

    private func viewerAtOnce(old: Bool) {
        let tag = old ? "F21-before" : "F21"
        launch(Self.base + ["-uiTestingPicturesSlow"] + (old ? ["-uiTestingOld", "F21"] : []))
        guard openTodaysPicture() else { return XCTFail("no viewer") }
        sleep(2)
        guard let pic = shownPicture() else { return XCTFail("no picture box") }
        let f = pic.frame
        let g = Grid.of(XCUIScreen.main.screenshot().image, pointsWide: screenWidth, crop: f)
        shot(tag)
        log(tag, String(format: "picture box %@; spread of light %.1f (a flat box is under 3); ink %.2f",
                        NSCoder.string(for: f), g.spread, g.ink))
        if !old { XCTAssertGreaterThan(g.spread, 6, "the picture is drawn 2 s after the viewer opens") }
        any("viewer-close").tap()
        sleep(1)
    }

    // MARK: F22: opening Home's bands with the animations on never turns the screen black

    func testF22BandsOpenWithoutBlack() {
        let tag = "F22"
        // No -uiTesting: the card motions run as on a phone in a hand. The trace switch only adds the hidden trace. The
        // app comes back where it was left (LastPlace), so a screen left open by an earlier live launch is closed first.
        launch(["-uiTestingTrace", "-introDismissed", "NO"])
        sleep(2)
        if app.buttons["Back"].firstMatch.exists { app.buttons["Back"].firstMatch.tap(); sleep(2) }
        if any("viewer-close").exists { any("viewer-close").tap(); sleep(2) }
        if app.buttons["Close"].firstMatch.exists && !tab("Home").isHittable { app.buttons["Close"].firstMatch.tap(); sleep(2) }
        tab("Home").tap()
        sleep(3)
        let w = screenWidth
        var lines: [String] = []
        var worst = 0.0
        if any("intro-close").exists { any("intro-close").tap(); sleep(1) }
        // The tester's order, three times over: the black screen was seen once.
        for (cycle, id) in (0..<9).map({ ($0 / 3, ["band-2", "band-6", "band-10"][$0 % 3]) }) {
            if cycle > 0 && id == "band-2" { for _ in 0..<8 { app.swipeDown(velocity: .fast) }; sleep(1) }
            let band = any(id)
            for _ in 0..<6 where !(band.exists && band.isHittable) { app.swipeUp(velocity: .slow); sleep(1) }
            guard band.exists, band.isHittable else { lines.append("\(id): not reached"); continue }
            let t0 = Date()
            band.tap()
            var frames: [(Double, XCUIScreenshot)] = []
            while Date().timeIntervalSince(t0) < 3.4 {
                frames.append((Date().timeIntervalSince(t0), XCUIScreen.main.screenshot()))
                usleep(150_000)
            }
            for (k, f) in frames.enumerated() {
                let g = Grid.of(f.1.image, pointsWide: w)
                worst = max(worst, g.black)
                lines.append(String(format: "%d %@ %.2f s: black %.2f, ink %.2f, mean light %.0f", cycle, id, f.0, g.black, g.ink, g.mean))
                if g.black > 0.4 || (cycle == 0 && k % 4 == 0) { shot(String(format: "%@-%d-%@-%02d", tag, cycle, id, k), f.1) }
            }
        }
        app.swipeUp(velocity: .fast)
        app.swipeUp(velocity: .fast)
        sleep(2)
        let end = Grid.of(XCUIScreen.main.screenshot().image, pointsWide: w)
        worst = max(worst, end.black)
        lines.append(String(format: "after two swipes: black %.2f; worst %.2f", end.black, worst))
        log(tag, lines.joined(separator: "\n"))
        XCTAssertLessThan(worst, 0.6, "the screen never goes black")
        app.terminate()
    }

    // MARK: F18: a quit in an essay or in the viewer comes back to it

    func testF18EssayAndViewerComeBackAfterAQuit() {
        let args = Self.base + ["-uiTestingRestore"]
        // From nothing kept: an earlier test of the suite may have quit with a screen open (fix/ci-417334c).
        launch(args + ["-uiTestingForgetPlace"])
        guard openFromLatest("Folding a Protein") else { return XCTFail("no essay row") }
        XCTAssertTrue(app.buttons["Back"].firstMatch.waitForExistence(timeout: 30), "the reader")
        sleep(4)
        relaunch(args)
        let readerBack = app.buttons["Back"].firstMatch.waitForExistence(timeout: 30)
        shot("F18-essay-after-quit")
        XCTAssertTrue(readerBack, "the essay comes back after a quit")
        if readerBack { app.buttons["Back"].firstMatch.tap(); sleep(2) }

        guard openTodaysPicture() else { return XCTFail("no viewer") }
        app.swipeLeft()
        sleep(2)
        let before = shownPicture()?.identifier ?? ""
        relaunch(args)
        let viewer = any("viewer-close").waitForExistence(timeout: 30)
        sleep(2)
        let after = shownPicture()?.identifier ?? ""
        shot("F18-viewer-after-quit")
        XCTAssertTrue(viewer, "the viewer comes back after a quit")
        XCTAssertEqual(after, before, "at the same picture")
        if any("viewer-close").exists { any("viewer-close").tap(); sleep(2) }

        // The viewer closed, a quit on the tab under it: the tab comes back, with nothing over it.
        relaunch(args)
        XCTAssertTrue(tab("Gallery").waitForExistence(timeout: 40), "the tabs")
        sleep(4)
        let coverAfterClose = app.buttons["Back"].firstMatch.exists || any("viewer-close").exists
        shot("F18-tab-after-close-and-quit")
        log("F18", "essay back: \(readerBack); viewer back: \(viewer); picture before \(before), after \(after); " +
            "after a close and a quit: gallery tab \(tab("Gallery").isSelected), a screen over it \(coverAfterClose)")
        XCTAssertFalse(coverAfterClose, "a screen closed before the quit does not come back")
        XCTAssertTrue(tab("Gallery").isSelected, "the tab left comes back")
        tab("Home").tap()
        sleep(1)
    }

    /// An address opens the app while an essay was left open: the essay is not reopened then, and a quit later on a tab
    /// comes back to that tab, never to the old essay (fix/ci-417334c).
    #if AM_ISOLATED_REGRESSION
    func testF18AddressForgetsTheScreenLeftOpen() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testF18AddressForgetsTheScreenLeftOpen() { addressForgets(old: false) }
    #endif
    #if AM_ISOLATED_REGRESSION
    func testF18AddressForgetsBefore() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testF18AddressForgetsBefore() throws { try diagnosticsOnly(); addressForgets(old: true) }
    #endif

    private func addressForgets(old: Bool) {
        let tag = old ? "F18L-before" : "F18L"
        let args = Self.base + ["-uiTestingRestore"] + (old ? ["-uiTestingOld", "F18L"] : [])
        launch(args + ["-uiTestingForgetPlace"])
        guard openFromLatest("Folding a Protein") else { return XCTFail("no essay row") }
        XCTAssertTrue(app.buttons["Back"].firstMatch.waitForExistence(timeout: 30), "the reader")
        sleep(3)
        app.terminate()
        sleep(2)
        // A cold start by the site's home address (a link in Messages or Safari): Home, the essay stays closed.
        app = XCUIApplication()
        app.launchArguments = args
        #if AM_ISOLATED_REGRESSION
        XCTFail("Unexpected system handoff in isolated regression")
        #else
        app.open(URL(string: "https://artificial-minds.org/")!)
        #endif
        let home = tab("Home").waitForExistence(timeout: 40)
        sleep(4)
        let essayOverAddress = app.buttons["Back"].firstMatch.exists
        shot("\(tag)-after-address")
        relaunch(args)
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 40), "the tabs")
        sleep(4)
        let essayLater = app.buttons["Back"].firstMatch.exists
        shot("\(tag)-quit-after-address")
        log(tag, "home by address: \(home); essay over it: \(essayOverAddress); after a quit on Home: essay \(essayLater), " +
            "Home selected \(tab("Home").isSelected)")
        if essayLater { app.buttons["Back"].firstMatch.tap(); sleep(2) }
        if old { return }
        XCTAssertTrue(home, "Home opens from its address")
        XCTAssertFalse(essayOverAddress, "the address wins over the essay left open")
        XCTAssertFalse(essayLater, "a quit on Home comes back to Home, never to the old essay")
        XCTAssertTrue(tab("Home").isSelected, "Home is the tab")
    }

    // MARK: F16: Contents never breaks a word at the accessibility sizes (iPad)

    func testF16ContentsWordsWholeAtAX3() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the Contents column is an iPad's")
        launch(Self.base + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        guard openFromLatest("Your Order Is on the Truck") else { return XCTFail("no essay row") }
        XCTAssertTrue(app.buttons["Back"].firstMatch.waitForExistence(timeout: 30), "the reader")
        sleep(4)
        // The page itself may hold the word "Contents" far down; the app's header is the one on screen.
        let screen = app.windows.firstMatch.frame
        func onScreenHeader() -> XCUIElement? {
            let all = app.staticTexts.matching(NSPredicate(format: "label == 'Contents'"))
            for k in 0..<min(all.count, 6) {
                let e = all.element(boundBy: k)
                if e.exists, e.frame.minY >= screen.minY, e.frame.maxY <= screen.maxY, e.frame.width > 1 { return e }
            }
            return nil
        }
        let column = onScreenHeader() != nil
        var lines = ["column at the start: \(column)"]
        shot("F16-reader")
        XCTAssertFalse(column, "no Contents column at AX3")
        if !column { app.buttons["Contents"].firstMatch.tap(); sleep(2) }
        guard let header = onScreenHeader() else { log("F16", lines.joined(separator: "\n")); return XCTFail("Contents shows") }
        let f = header.frame
        lines.append("header \(NSCoder.string(for: f)): one line if its width is over twice its height")
        shot("F16-contents")
        log("F16", lines.joined(separator: "\n"))
        XCTAssertGreaterThan(f.width, f.height * 2, "the header 'Contents' is on one line")
        app.terminate()
    }

    // MARK: F17: what the tester's double tap and pinch reached on the iPad mini

    func testF17TesterGesturesInTheViewer() {
        launch(Self.base)
        guard openTodaysPicture() else { return XCTFail("no viewer") }
        sleep(3)
        guard let pic = shownPicture() else { return XCTFail("no picture") }
        let before = pic.frame
        let img = app.images.firstMatch
        var lines = ["picture \(NSCoder.string(for: before))"]
        if img.exists {
            lines.append("app.images.firstMatch: '\(img.label.prefix(40))' id '\(img.identifier)' \(NSCoder.string(for: img.frame))")
        } else {
            lines.append("app.images.firstMatch: none")
        }
        // The tester's steps: a double tap on app.images.firstMatch, then a pinch of 2.5 on it.
        if img.exists {
            img.doubleTap(); sleep(2)
            lines.append("after the tester's double tap: picture \(NSCoder.string(for: pic.frame))")
            img.doubleTap(); sleep(1)
            img.pinch(withScale: 2.5, velocity: 2); sleep(2)
            lines.append("after the tester's pinch 2.5: picture \(NSCoder.string(for: pic.frame))")
            img.pinch(withScale: 0.4, velocity: -2); sleep(1)
        }
        // At the middle of the picture: a double tap, and a pinch the iPad's recogniser counts (scale 6, step 1).
        pic.doubleTap(); sleep(2)
        let tapped = pic.frame
        pic.doubleTap(); sleep(1)
        pic.pinch(withScale: 6, velocity: 2); sleep(2)
        let pinched = pic.frame
        lines.append("double tap on the picture: \(NSCoder.string(for: tapped)), \(String(format: "%.2f", tapped.width / before.width))x")
        lines.append("pinch 6 on the picture: \(NSCoder.string(for: pinched)), \(String(format: "%.2f", pinched.width / before.width))x")
        log("F17", lines.joined(separator: "\n"))
        XCTAssertGreaterThan(tapped.width, before.width * 1.5, "a double tap on the picture zooms")
        XCTAssertGreaterThan(pinched.width, before.width * 1.3, "a pinch on the picture zooms")
        pic.doubleTap(); sleep(1)
        any("viewer-close").tap()
        sleep(1)
    }

    // MARK: F13: the accessibility audit on every screen, every issue listed (sorted in the report)

    func testF13Audits() throws {
        try diagnosticsOnly()
        launch(Self.base)
        audit("home")
        let band = any("band-2")
        if band.exists && band.isHittable { band.tap(); sleep(2); audit("home-card-open") }
        for t in ["Latest", "Gallery", "Experiments"] { tab(t).tap(); sleep(3); audit(t.lowercased()) }
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        sleep(2)
        audit("settings")
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        app.buttons["Search"].firstMatch.tap()
        sleep(2)
        audit("search")
        let field = app.textFields["search-field"].firstMatch
        if field.exists { field.tap(); field.typeText("toddler\n"); sleep(3); audit("search-results") }
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        if openTodaysPicture() { sleep(2); audit("viewer"); any("viewer-close").tap(); sleep(1) }
        tab("Experiments").tap()
        sleep(2)
        let x = app.buttons.matching(NSPredicate(format: "label CONTAINS 'The Mirror Search'")).firstMatch
        if x.exists && x.isHittable { x.tap(); sleep(6); audit("experiment"); app.buttons["Close"].firstMatch.tap(); sleep(2) }
        if openFromLatest("Folding a Protein") {
            _ = app.buttons["Back"].firstMatch.waitForExistence(timeout: 30)
            sleep(4)
            audit("reader")
            app.buttons["Back"].firstMatch.tap()
            sleep(1)
        }
    }

    private static let auditNames: [(XCUIAccessibilityAuditType, String)] = [
        (.contrast, "contrast"), (.elementDetection, "element detection"), (.hitRegion, "hit region"),
        (.sufficientElementDescription, "description"), (.dynamicType, "dynamic type"), (.textClipped, "text clipped"),
        (.trait, "trait"),
    ]

    private func audit(_ screen: String) {
        var lines: [String] = []
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                let kind = Self.auditNames.first { issue.auditType == $0.0 }?.1 ?? "type \(issue.auditType.rawValue)"
                var el = "no element"
                if let e = issue.element {
                    el = "type \(e.elementType.rawValue) '\(e.label.prefix(60))' id '\(e.identifier)' \(NSCoder.string(for: e.frame))"
                }
                lines.append("\(kind) | \(el) | \(issue.compactDescription)")
                return true
            }
        } catch {
            lines.append("audit error: \(error)")
        }
        log("F13-audit-\(screen)", "\(lines.count) issues\n" + lines.joined(separator: "\n"))
    }
}

/// A screenshot made small: the light of each cell, 0 (black) to 255 (white).
struct Grid {
    var cols: Int
    var rows: Int
    var luma: [Double]

    /// `crop` is in points; `pointsWide` is the screen's width in points, which gives the screenshot's scale.
    static func of(_ image: UIImage, pointsWide: CGFloat, crop: CGRect? = nil, cols: Int = 40, rows: Int = 80) -> Grid {
        guard var cg = image.cgImage else { return Grid(cols: cols, rows: rows, luma: []) }
        if let crop, pointsWide > 0 {
            let s = CGFloat(cg.width) / pointsWide
            let r = CGRect(x: crop.minX * s, y: crop.minY * s, width: crop.width * s, height: crop.height * s).integral
            if let c = cg.cropping(to: r) { cg = c }
        }
        var px = [UInt8](repeating: 0, count: cols * rows * 4)
        let space = CGColorSpaceCreateDeviceRGB()
        px.withUnsafeMutableBytes { buf in
            if let ctx = CGContext(data: buf.baseAddress, width: cols, height: rows, bitsPerComponent: 8, bytesPerRow: cols * 4,
                                   space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
                ctx.interpolationQuality = .medium
                ctx.draw(cg, in: CGRect(x: 0, y: 0, width: cols, height: rows))
            }
        }
        var l: [Double] = []
        l.reserveCapacity(cols * rows)
        for i in 0..<(cols * rows) {
            l.append(0.299 * Double(px[4 * i]) + 0.587 * Double(px[4 * i + 1]) + 0.114 * Double(px[4 * i + 2]))
        }
        return Grid(cols: cols, rows: rows, luma: l)
    }

    private func share(_ test: (Double) -> Bool) -> Double {
        luma.isEmpty ? 0 : Double(luma.filter(test).count) / Double(luma.count)
    }
    /// Cells nearly black.
    var black: Double { share { $0 < 24 } }
    /// Cells darker than paper.
    var ink: Double { share { $0 < 200 } }
    var mean: Double { luma.isEmpty ? 0 : luma.reduce(0, +) / Double(luma.count) }
    /// How far the cells' light spreads round its mean: a flat box is near 0, a picture well above.
    var spread: Double {
        guard !luma.isEmpty else { return 0 }
        let m = mean
        return (luma.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(luma.count)).squareRoot()
    }
    /// The share of the reference's dark cells (a picture's) that are still there, within 30 of their light.
    func match(_ ref: Grid) -> Double {
        guard luma.count == ref.luma.count, !luma.isEmpty else { return 0 }
        var dark = 0, same = 0
        for i in 0..<luma.count where ref.luma[i] < 150 {
            dark += 1
            if abs(luma[i] - ref.luma[i]) < 30 { same += 1 }
        }
        return dark == 0 ? 0 : Double(same) / Double(dark)
    }
}
