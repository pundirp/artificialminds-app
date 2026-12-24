import XCTest

/// The website's small touches that need the app's web view to let them through.
final class PageColoursTests: FingerCase {
    /// The site's pink paper shows where a page is pulled past its start or its end, and nowhere else.
    func testAPullPastThePagesEndsShowsPink() {
        launch()
        openEssay(.likelyStory)
        // #fceeeb, the site's own.
        func pink(_ r: Int, _ g: Int, _ b: Int) -> Bool { abs(r - 252) < 5 && abs(g - 238) < 5 && abs(b - 235) < 5 }
        let page = pagePart, band = page.height * 0.06
        let head = page.divided(atDistance: band, from: .minYEdge).slice
        // As wide as the page: an iPad's Contents column at its side is not pulled.
        let low = window.insetBy(dx: 0, dy: band).divided(atDistance: band, from: .maxYEdge).slice
        let foot = CGRect(x: page.minX, y: low.minY, width: page.width, height: low.height)
        let rest = share(of: head, pink), atStart = mostOf(head, whileDragging: 0.6 * page.height, pink)
        goToChapter("summary")
        let end = app.pageShare
        bring(end, "the page's last line")
        drag(-0.5 * page.height)
        settledLook(page)
        let restFoot = share(of: foot, pink), atEnd = mostOf(foot, whileDragging: -0.6 * page.height, pink)
        settledLook(page)
        say("pink over the start \(rest), pulled \(atStart); under the end \(restFoot), pulled \(atEnd); after \(share(of: foot, pink))")
        XCTAssertLessThan(rest, 0.02, "no pink on a page at rest at its start")
        XCTAssertGreaterThan(atStart, 0.9, "pink where the page is pulled past its start")
        XCTAssertLessThan(restFoot, 0.02, "no pink on a page at rest at its end")
        XCTAssertGreaterThan(atEnd, 0.9, "pink where the page is pulled past its end")
        XCTAssertLessThan(share(of: foot, pink), 0.02, "no pink when the page is back")
    }

    /// Selected words stand on pale red, as on the website, and Copy in the system's own menu reaches the page: it draws its
    /// two red quotation marks beside them.
    func testSelectedWordsArePaleRedAndCopyReachesThePage() {
        launch(environment: ["AM_PROBE": """
        (function () { var w = window;
          if (!w.amMarks) { w.amMarks = { copies: 0, marks: 0 };
            document.addEventListener('copy', function () { w.amMarks.copies++; });
            new MutationObserver(function () { var q = document.querySelectorAll('.am-quotes svg').length; if (q > w.amMarks.marks) w.amMarks.marks = q; })
              .observe(document.documentElement, { childList: true, subtree: true }); }
          return JSON.stringify(w.amMarks); })()
        """])
        openEssay(.likelyStory)
        guard let words = pageWordsInSight().filter({ $0.label.count > 90 && readable.contains($0.frame) }).max(by: { $0.label.count < $1.label.count }) else { return XCTFail("no words to select") }
        // A finger rests on the middle of the paragraph's first line.
        let line = words.frame.divided(atDistance: min(words.frame.height, 28), from: .minYEdge).slice
        restOn(CGPoint(x: line.midX, y: line.midY))
        let copy = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Copy' AND (elementType == %d OR elementType == %d)",
                                                                        XCUIElement.ElementType.menuItem.rawValue, XCUIElement.ElementType.button.rawValue)).firstMatch
        appears(copy, "Copy in the system's menu over the selected word")
        let around = words.frame.insetBy(dx: 0, dy: -words.frame.height * 0.1).intersection(window)
        let red = share(of: around) { r, g, b in r > 225 && r - g > 14 && r - b > 14 && g > 170 }
        let blue = share(of: around) { r, g, b in b - r > 14 }
        say("the selected word: pale red \(red), blue \(blue) of the paragraph")
        XCTAssertGreaterThan(red, 0.002, "the selected word stands on pale red")
        XCTAssertLessThan(blue, 0.001, "nothing of the selection is blue")
        tap(copy, "Copy")
        let told = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace-tail' AND label CONTAINS %@", "\"copies\":1,\"marks\":2")).firstMatch
        appears(told, "the page's word that it was told of the copy and drew two marks", within: 5)
    }
}
