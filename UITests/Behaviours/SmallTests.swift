import XCTest

/// Scratch, never merge.
final class SmallTests: FingerCase {
    private func keep(_ what: String) {
        let shot = XCUIScreen.main.screenshot().image
        knownWindow = nil
        let w = window, k = CGFloat(shot.cgImage?.width ?? 0) / shot.size.width
        var ink = -1.0
        if let cut = shot.cgImage?.cropping(to: CGRect(x: (w.minX + 10) * k, y: (w.minY + 90) * k, width: (w.width - 20) * k, height: (w.height - 110) * k)) {
            var px = [UInt8](repeating: 0, count: 200 * 200)
            let c = CGContext(data: &px, width: 200, height: 200, bitsPerComponent: 8, bytesPerRow: 200, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)
            c?.draw(cut, in: CGRect(x: 0, y: 0, width: 200, height: 200))
            ink = Double(px.filter { $0 < 225 }.count) / 40000
        }
        say("KEEP \(what): the window \(w), ink in it \(String(format: "%.3f", ink)), the shared look says \(String(format: "%.4f", look(pagePart).ink))")
        let a = XCTAttachment(image: shot, quality: .medium)
        a.name = what
        a.lifetime = .keepAlways
        add(a)
    }

    /// First on a new simulator, three of them at once: how long the page is blank.
    func testA1Kill() {
        launch(.fresh, ["-uiTestingKillWebOnce"])
        goTo("Latest")
        let row = app.buttons["latest-" + Essay.law.id].firstMatch
        bring(row, "the row")
        tap(row, "the row")
        articleShown("the Law")
        let began = Date(), part = pagePart
        var last: Bool?, line: [String] = []
        while Date().timeIntervalSince(began) < 14 {
            let t = Date().timeIntervalSince(began), full = look(part).ink > Self.blankInk
            if full != last { line.append(String(format: "%.1f %@", t, full ? "drawn" : "blank")) }
            last = full
        }
        say("KILL: \(line)")
        for l in any("reader-trace").label.components(separatedBy: "\n") where ["killing", "ended", "blank", "commit", "ready", "painted"].contains(where: { l.contains($0) }) { say("KILL T \(l.prefix(120))") }
    }

    /// An essay opened in a small window: is its page drawn there?
    func testB1PageInASmallWindow() throws {
        try XCTSkipUnless(isPad)
        launch()
        makeTheWindowSmall()
        _ = searchInFull(for: "memory")
        tap(found("search-row"), "the first result")
        articleShown("Attention")
        for n in 0..<4 { keep("page \(n)") }
        turn(.landscapeLeft)
        for n in 0..<2 { keep("on its side \(n)") }
        XCTFail("the pictures are kept")
    }

    /// A small window that nobody made is a fault.
    func testB2NobodyMadeIt() throws {
        try XCTSkipUnless(isPad)
        launch()
        makeTheWindowSmall()
        madeSmall = false
        UserDefaults.standard.set(false, forKey: Self.smallOnce)
        var said: [String] = []
        XCTExpectFailure("the check speaks") { said.append($0.compactDescription); return true }
        continueAfterFailure = true
        keepTheWindowWhole("in this test")
        say("NOBODY: \(said)")
        madeSmall = true
    }
}
