import XCTest

/// Step 6 reviewer: Submission/REVIEW-NOTES.md, step by step and word for word, as a reviewer does it. Each test is one
/// numbered step of "How to see each feature" (or one claim of the notes), its pictures labelled with the step.
/// Online here; the offline steps are in S6ROfflineTests. The test names keep the notes' order.
final class S6RNotesTests: S6RNav {

    /// "1. Home: tap any band to open it, then Read. The open card's illustration moves (Reduce Motion stops it)."
    func test1_HomeBandThenRead() {
        launchClean()
        closeIntro()
        shot("n1-home")
        // The band is found and tapped through one snapshot of the tree (the list rebuilds while it scrolls).
        var f = frameOf(id: "band-3")
        let h = app.windows.firstMatch.frame.height
        for _ in 0..<6 where f == nil || f!.minY < 120 || f!.minY > h - 200 { if let g = f, g.minY < 120 { swipeDown(1) } else { swipeUp(1) }; f = frameOf(id: "band-3") }
        guard let bf = f else { say("n1: band-3 NOT FOUND"); return }
        tapPoint(CGPoint(x: bf.midX, y: bf.minY + min(30, bf.height / 2))); pause(2.5)
        say("n1: band-3 tapped at frame \(bf); after: \(frameOf(id: "band-3").map { "\($0)" } ?? "none")")
        shot("n1-band-3-open")
        // iPad: the open column loses its "3. " label, so its motion is measured on the whole window (nothing else moves).
        let b = band(3).exists ? band(3) : app.windows.firstMatch
        let read = app.buttons["Read"].firstMatch
        say("n1: Read button exists \(read.exists) hittable \(read.isHittable)")
        let m = motion(of: b, "n1 open band-3")
        say("n1: the open card's illustration moves: \(m > 0.5) (max difference \(String(format: "%.2f", m)))")
        if read.exists {
            if !read.isHittable { swipeUp(1) }
            read.tap()
            waitReader("n1 Read")
            pause(1.5); shot("n1-reader-after-Read")
            // "footnotes in a sheet": the first source mark of this essay (the toddler essay has numbered marks).
            if let fn = pageLink("1", swipes: 6) {
                fn.tap(); pause(2); shot("n1-footnote-after-tap")
                say("n1: after the footnote tap: sheets \(app.sheets.count), other windows texts \(app.staticTexts.count)")
                swipeDown(1); pause(1)
            } else { say("n1: no footnote mark '1' found in 6 swipes") }
            readerBack("n1")
        }
        shot("n1-back-on-home")
    }

    /// "2. Gallery: tap Today's picture or any picture to open the viewer. "..." gives Share, Copy link and Save to
    /// Photos." and "A picture viewer: pinch to zoom, swipe through the collection, Share, Copy link and Save to Photos
    /// (add-only)."
    func test2_GalleryViewer() {
        launchClean()
        guard tab("Gallery") else { return }
        shot("n2-gallery")
        guard tapIfThere(app.descendants(matching: .any)["gallery-today"].firstMatch, "n2 Today's picture") else { return }
        pause(3); shot("n2-viewer-today")
        let more = app.buttons["More"].firstMatch
        if tapIfThere(more, "n2 More") {
            pause(1.2); shot("n2-more-menu")
            let items = ["Share", "Copy link", "Save to Photos"].map { "\($0) \(app.buttons[$0].firstMatch.exists)" }
            say("n2: menu items " + items.joined(separator: ", "))
            if tapIfThere(app.buttons["Copy link"].firstMatch, "n2 Copy link") {
                pause(0.5); shot("n2-copy-link-flash")
                say("n2: 'Link copied' shown \(text(containing: "Link copied").exists)")
            }
        }
        pause(1.5)
        // Share, twice: the first share sheet after a boot is the simulator's slow start (brief 4.6); judge the second.
        for i in 1...2 {
            if tapIfThere(more, "n2 More (share \(i))") && tapIfThere(app.buttons["Share"].firstMatch, "n2 Share \(i)") {
                let t0 = Date()
                let sheet = app.otherElements["ActivityListView"].firstMatch
                let up = sheet.waitForExistence(timeout: 15)
                say("n2: share sheet \(i) in the tree \(up) after \(String(format: "%.1f", Date().timeIntervalSince(t0))) s")
                pause(1.5); shot("n2-share-sheet-\(i)")
                dismissShare()
                say("n2: after closing the share sheet: viewer still open \(app.buttons["viewer-close"].exists)")
            }
        }
        shot("n2-after-share")
        // Save to Photos: the system's question, its purpose text, and the answer (Allow on the iPhone, Don't Allow on
        // the iPad, so both outcomes are seen).
        if tapIfThere(more, "n2 More (save)") && tapIfThere(app.buttons["Save to Photos"].firstMatch, "n2 Save to Photos") {
            pause(1.5)
            answerAlert(isPad ? "Don" : "Allow")
            pause(2.5); shot("n2-after-save")
            say("n2: after save: 'Saved to Photos' \(text(containing: "Saved to Photos").exists), 'Not saved' \(text(containing: "Not saved").exists)")
            screenTexts("n2-after-save")
        }
        // Pinch to zoom on the picture itself (brief 4.6: scale 6), a double tap, then a swipe to the next pictures.
        let pic = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
        if pic.exists {
            say("n2: picture \(pic.identifier) frame \(pic.frame)")
            pic.pinch(withScale: 6, velocity: 4); pause(1.5); shot("n2-pinched")
            say("n2: picture frame after pinch \(pic.frame)")
            pic.doubleTap(); pause(1.5); shot("n2-double-tap")
            pic.doubleTap(); pause(1.5)
            for i in 1...3 {
                app.windows.firstMatch.swipeLeft(); pause(1.5)
                let now = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
                say("n2: after swipe \(i): \(now.identifier)")
                shot("n2-swipe-\(i)")
            }
        } else { say("n2: no viewer-picture element") }
        _ = tapIfThere(app.buttons["viewer-close"].firstMatch, "n2 close"); pause(1.5)
        // "or any picture": a picture of the grid.
        swipeUp(1)
        let gridPic = app.buttons.matching(NSPredicate(format: "label != '' AND NOT (label CONTAINS[c] 'Today')")).allElementsBoundByIndex
            .first { !["Home", "Latest", "Gallery", "Experiments", "Settings", "Search", "Open the gallery"].contains($0.label) && $0.frame.minY > 200 && $0.frame.maxY < app.windows.firstMatch.frame.maxY - 110 && $0.frame.height > 60 && $0.isHittable }
        if let g = gridPic { say("n2: grid picture '\(g.label)'"); g.tap(); pause(3); shot("n2-viewer-from-grid"); _ = tapIfThere(app.buttons["viewer-close"].firstMatch, "n2 close") }
        else { say("n2: no grid picture found") }
        _ = tab("Home")
    }

    /// "3. Search: tap the magnifying glass and type "thermostat" or "law"."
    func test3_Search() {
        launchClean()
        let glass = button("Search")
        say("n3: Search button frame \(glass.frame) in window \(app.windows.firstMatch.frame) (notes: top right)")
        let n1 = search("thermostat")
        shot("n3-thermostat")
        screenTexts("n3-thermostat", limit: 20)
        if n1 > 0 {
            app.buttons.matching(identifier: "search-row").firstMatch.tap()
            waitPage("n3 thermostat result"); pause(2); shot("n3-thermostat-landing")
            let line = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'thermostat'")).firstMatch
            say("n3: a line with 'thermostat' on screen at the landing: \(line.exists && line.frame.minY > 60 && line.frame.maxY < app.windows.firstMatch.frame.maxY) \(line.exists ? "\(line.frame)" : "none")")
            leave("n3")
        }
        let n2 = search("law")
        shot("n3-law")
        screenTexts("n3-law", limit: 20)
        if n2 > 0 {
            app.buttons.matching(identifier: "search-row").firstMatch.tap()
            waitPage("n3 law result"); pause(2); shot("n3-law-landing")
            leave("n3")
        }
        closeSearch()
        shot("n3-after")
    }

    /// "7. Reader: open "Artificial Minds and the Law" from Home or Latest. Tap the list button for Contents. Scroll: the
    /// bars hide and come back. Links to other websites open in Safari." With the reader's More (text size, Copy link)
    /// and "sharing a selected passage with a link to it".
    func test7_Reader() {
        launchClean()
        guard openFromLatest("Artificial Minds and the Law") else { return }
        waitReader("n7 law"); pause(2); shot("n7-law-open")
        if tapIfThere(button("Contents"), "n7 Contents") {
            pause(1.5); shot("n7-contents")
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Outside the United States'")).firstMatch
            if row.exists { row.tap(); pause(2.5); shot("n7-after-chapter-jump")
                let head = webView.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Outside the United States'")).firstMatch
                say("n7: after the jump the heading is at \(head.exists ? "\(head.frame)" : "none")")
            } else { say("n7: no 'Outside the United States' row"); swipeDown(1) }
        }
        let back = button("Back")
        say("n7: bars before scroll: Back exists \(back.exists) hittable \(back.isHittable)")
        swipeUp(3); pause(1)
        say("n7: after scrolling down: Back exists \(back.exists) hittable \(back.isHittable) navbars \(app.navigationBars.count)")
        shot("n7-scrolled-down-bars")
        swipeDown(1); pause(1.2)
        say("n7: after scrolling up: Back exists \(back.exists) hittable \(back.isHittable)")
        shot("n7-scrolled-up-bars")
        // The bars stayed after quick flicks in runs 2 to 4: try a reader's slow, steady scroll too.
        func barTop() -> String { nodes().first { $0.label == "Back" }.map { "\($0.frame.minY)" } ?? "none" }
        let win = app.windows.firstMatch
        for i in 1...3 {
            win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.1, thenDragTo: win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)), withVelocity: .slow, thenHoldForDuration: 0.1)
            pause(0.4)
            say("n7: slow scroll down \(i): Back top \(barTop())")
        }
        shot("n7-slow-scrolled-down-bars")
        pause(2); say("n7: 2 s later: Back top \(barTop())"); shot("n7-slow-scrolled-down-bars-later")
        win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).press(forDuration: 0.1, thenDragTo: win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)), withVelocity: .slow, thenHoldForDuration: 0.1)
        pause(0.8); say("n7: slow scroll up: Back top \(barTop())"); shot("n7-slow-scrolled-up-bars")
        if tapIfThere(app.buttons["More"].firstMatch, "n7 More") {
            pause(1.2); shot("n7-more-menu")
            say("n7: More holds Larger \(app.buttons["Larger"].exists) Smaller \(app.buttons["Smaller"].exists) Copy link \(app.buttons["Copy link"].exists)")
            if app.buttons["Larger"].exists { app.buttons["Larger"].tap(); pause(1.5); shot("n7-larger") }
            if tapIfThere(app.buttons["More"].firstMatch, "n7 More again"), app.buttons["Smaller"].exists { app.buttons["Smaller"].tap(); pause(1.2) }
        }
        // A selected passage: press on a paragraph and look at the menu.
        // A selected passage: a long press on a word of the text, then the menu the system shows.
        let w = app.windows.firstMatch
        // Press on the first word of a long line of text that is well inside the screen (run 3 pressed between paragraphs).
        let hgt = w.frame.height
        let line = nodes(webView).first { $0.type == "\(XCUIElement.ElementType.staticText.rawValue)" && $0.label.count > 60 && $0.frame.minY > hgt * 0.3 && $0.frame.maxY < hgt * 0.75 }
        if let l = line {
            say("n7: pressing on the text '\(l.label.prefix(40))' at \(l.frame)")
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: l.frame.minX + 30, dy: l.frame.minY + 9)).press(forDuration: 1.5)
        } else {
            say("n7: no long line of text found; pressing at the middle")
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5)).press(forDuration: 1.5)
        }
        pause(1.5)
        shot("n7-selection-menu")
        let editWords = ["Copy", "Share", "Look Up", "Translate", "Select All", "Highlight", "Search Web", "Forward"]
        let menuLabels = nodes().filter { n in n.type == "\(XCUIElement.ElementType.menuItem.rawValue)" || (n.type == "\(XCUIElement.ElementType.button.rawValue)" && editWords.contains { n.label.hasPrefix($0) }) }.map { $0.label }
        say("n7: selection menu items \(menuLabels)")
        // From the same kind of snapshot (live queries on vanishing menus went stale in run 2).
        let shareFrame = nodes().last { n in (n.type == "\(XCUIElement.ElementType.menuItem.rawValue)" || n.type == "\(XCUIElement.ElementType.button.rawValue)") && n.label.hasPrefix("Share") }?.frame
        // The reader's own toolbar Share sits at the top; the edit menu's Share sits near the selection.
        if let f = shareFrame, f.minY > 80 {
            tapPoint(CGPoint(x: f.midX, y: f.midY)); pause(4); shot("n7-selection-share"); screenTexts("n7-selection-share", limit: 20)
            dismissShare()
        } else {
            let more = app.descendants(matching: .any).matching(NSPredicate(format: "elementType == %d AND (label CONTAINS[c] 'more' OR identifier CONTAINS[c] 'forward')", XCUIElement.ElementType.menuItem.rawValue)).firstMatch
            if more.exists { more.tap(); pause(1.2); shot("n7-selection-menu-more"); say("n7: more menu items \(app.menuItems.allElementsBoundByIndex.map { $0.label })")
                let s2 = app.menuItems.matching(NSPredicate(format: "label BEGINSWITH 'Share'")).firstMatch
                if s2.exists { s2.tap(); pause(4); shot("n7-selection-share"); screenTexts("n7-selection-share", limit: 20); dismissShare() }
            }
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap(); pause(0.8)
        }
        // An outside link: the essay's first one, "KSL reported" (www.ksl.com), opens in Safari; then back to the app.
        // Back to the essay's top (the iPhone's Contents sheet in run 4 had no row by that name): quick flicks down.
        for _ in 0..<14 { drag(0.25, 0.9); pause(0.3) }
        pause(1)
        if let l = pageLink("KSL reported", swipes: 20) {
            shot("n7-before-outside-link")
            l.tap()
            let inSafari = safariInFront(12)
            pause(3); shot("n7-outside-link-safari")
            if inSafari {
                let bc = safari.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Artificial Minds'")).firstMatch
                say("n7: Safari's way back to the app shown: \(bc.exists) '\(bc.exists ? bc.label : "")'")
                say("n7: Safari address field: \(safari.textFields.firstMatch.exists ? (safari.textFields.firstMatch.value as? String ?? "") : "none") / buttons \(safari.buttons.allElementsBoundByIndex.prefix(8).map { $0.label })")
                if bc.exists && bc.isHittable { bc.tap(); say("n7: tapped the way back") } else { app.activate() }
            } else { say("n7: the link did NOT bring Safari to the front; app texts follow"); screenTexts("n7-after-outside-link") }
            pause(2.5)
            say("n7: app in front again \(app.state == .runningForeground); reader Back exists \(button("Back").exists)")
            shot("n7-back-in-app")
        } else { say("n7: 'KSL reported' NOT FOUND") }
        readerBack("n7")
        _ = tab("Home")
    }

    /// Settings, as the notes name it: "Settings (gear, top left)", "Privacy policy: Settings > Privacy Policy", the
    /// section "The app for iPhone and iPad", "Send a message" (opens nothing in a simulator build), About.
    func test8_Settings() {
        launchClean()
        let gear = button("Settings")
        say("n8: Settings button frame \(gear.frame) in window \(app.windows.firstMatch.frame) (notes: top left)")
        guard openSettings() else { return }
        shot("n8-settings"); screenTexts("n8-settings")
        for l in ["Smaller", "Larger"] {
            let b = app.buttons[l].firstMatch
            if b.exists { b.tap(); pause(0.8); shot("n8-text-size-\(l)") }
        }
        if app.buttons["Smaller"].exists { app.buttons["Smaller"].tap() }
        swipeUp(2); shot("n8-settings-lower"); screenTexts("n8-settings-lower")
        // Send a message: a simulator build opens nothing and stays in front.
        let send = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Send a message'")).firstMatch
        if send.exists {
            send.tap(); pause(3)
            say("n8: after Send a message: app in front \(app.state == .runningForeground), Safari in front \(safari.state == .runningForeground)")
            shot("n8-after-send-a-message")
            if safari.state == .runningForeground { app.activate(); pause(2) }
        } else { say("n8: no Send a message row") }
        // Privacy policy.
        let pp = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Privacy'")).firstMatch
        say("n8: privacy row label '\(pp.exists ? pp.label : "none")'")
        if !app.buttons["Done"].exists { _ = openSettings(); swipeUp(2) }
        if tapIfThere(pp, "n8 Privacy policy") {
            waitReader("n8 privacy"); pause(1.5); shot("n8-privacy-top")
            let sec = webView.staticTexts.matching(NSPredicate(format: "label CONTAINS 'The app for iPhone and iPad'")).firstMatch
            var seen = false
            for _ in 0..<14 {
                if sec.exists && sec.frame.minY > 90 && sec.frame.maxY < app.windows.firstMatch.frame.maxY - 60 { seen = true; break }
                swipeUp(1)
            }
            say("n8: privacy section 'The app for iPhone and iPad' on screen \(seen) frame \(sec.exists ? "\(sec.frame)" : "none")")
            shot("n8-privacy-app-section")
            swipeUp(1); shot("n8-privacy-app-section-more")
            readerBack("n8 privacy")
            pause(1); shot("n8-after-privacy-back")
            say("n8: after Back from the privacy policy: Settings shown \(app.buttons["Done"].exists)")
        }
        if !app.buttons["Done"].exists { _ = openSettings() }
        let about = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'About Artificial Minds'")).firstMatch
        if !about.isHittable { swipeUp(2) }
        if tapIfThere(about, "n8 About") {
            waitReader("n8 about"); pause(1.5); shot("n8-about")
            readerBack("n8 about"); pause(1)
        }
        closeSettings()
        shot("n8-end")
    }

    /// The iPad layout (and the iPhone in landscape): Home, Gallery, the viewer and the reader, both ways round.
    func test9_Layout() {
        launchClean()
        closeIntro()
        rotate(.landscapeLeft, "n9-home-landscape")
        _ = tab("Latest"); shot("n9-latest-landscape")
        _ = tab("Gallery"); shot("n9-gallery-landscape")
        if tapIfThere(app.descendants(matching: .any)["gallery-today"].firstMatch, "n9 today") { pause(3); shot("n9-viewer-landscape"); _ = tapIfThere(app.buttons["viewer-close"].firstMatch, "n9 close"); pause(1) }
        _ = tab("Experiments"); shot("n9-experiments-landscape")
        if openFromLatest("Who Killed Aldous Finch") { waitReader("n9 finch"); pause(2); shot("n9-reader-landscape")
            if tapIfThere(button("Contents"), "n9 Contents") { pause(1.5); shot("n9-contents-landscape"); let b = button("Contents"); if b.exists && b.isHittable { b.tap() } else { swipeDown(1) }; pause(1) }
            rotate(.portrait, "n9-reader-portrait")
            readerBack("n9")
        }
        XCUIDevice.shared.orientation = .portrait; pause(1.5)
        _ = tab("Home"); shot("n9-home-portrait")
        if openSettings() { shot("n9-settings-portrait"); closeSettings() }
    }
}
