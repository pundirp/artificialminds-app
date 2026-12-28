import XCTest
import CryptoKit

/// Scratch, never merge: the bar's name at rest, for a comparison point by point, and the ways out of a press.
final class PressTests: FingerCase {
    private func cut(_ img: UIImage, _ r: CGRect) -> CGImage? {
        guard let cg = img.cgImage else { return nil }
        let k = CGFloat(cg.width) / img.size.width
        return cg.cropping(to: CGRect(x: r.minX * k, y: r.minY * k, width: r.width * k, height: r.height * k))
    }
    private func keep(_ what: String, _ r: CGRect, of img: UIImage? = nil) {
        guard let c = cut(img ?? XCUIScreen.main.screenshot().image, r) else { return }
        let w = c.width, h = c.height
        var px = [UInt8](repeating: 0, count: w * h * 4)
        CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?
            .draw(c, in: CGRect(x: 0, y: 0, width: w, height: h))
        say("REST \(what): \(w)x\(h) \(SHA256.hash(data: Data(px)).prefix(6).map { String(format: "%02x", $0) }.joined()) at \(r)")
        let a = XCTAttachment(data: UIImage(cgImage: c).pngData()!, uniformTypeIdentifier: "public.png"); a.name = what; a.lifetime = .keepAlways; add(a)
    }
    private var logo: XCUIElement { app.buttons["bar-title"].firstMatch }
    private func around(_ f: CGRect) -> CGRect { f.insetBy(dx: -4, dy: 0) }
    private var homes: Int { any("app-trace").label.components(separatedBy: "the logo: home").count - 1 }
    private var juggles: String { let t = any("app-trace-icons"); return t.exists ? t.label : "none" }
    /// Drawn points in the top tenth of the name: none while it is down.
    private func tops(_ f: CGRect, _ i: UIImage) -> Double {
        let h = f.width * 276 / 2203
        return share(of: CGRect(x: f.minX, y: f.midY - h / 2, width: f.width, height: max(1, h / 10)), in: i) { max($0, $1, $2) < 170 }
    }
    /// Several pictures of one place under each other.
    private func strip(_ what: String, _ film: [UIImage], _ r: CGRect) {
        let all = film.compactMap { cut($0, r) }.prefix(24)
        guard let one = all.first else { return }
        let s = CGSize(width: one.width, height: (one.height + 4) * all.count), f = UIGraphicsImageRendererFormat(); f.scale = 1
        let i = UIGraphicsImageRenderer(size: s, format: f).image { c in
            UIColor.red.setFill(); c.fill(CGRect(origin: .zero, size: s))
            for (n, p) in all.enumerated() { UIImage(cgImage: p).draw(in: CGRect(x: 0, y: n * (one.height + 4), width: one.width, height: one.height)) }
        }
        let a = XCTAttachment(data: i.pngData()!, uniformTypeIdentifier: "public.png"); a.name = what; a.lifetime = .keepAlways; add(a)
    }

    func testAtRest() {
        ToolWaits.off()
        for size in ["XS", "L", "XXXL", "AccessibilityXXXL"] {
            launch(textSize: size)
            let f = atRest(logo)
            keep("rest-\(size)", around(f))
            guard size == "L" else { continue }
            say("TREE \(logo.label) \(logo.frame) \(logo.isHittable) pieces \(logo.descendants(matching: .any).count) all \(app.buttons.matching(identifier: "bar-title").count)")
            // The place to tap: just inside its corners, and just outside.
            for (dx, dy) in [(CGFloat(2), CGFloat(2)), (f.width - 2, f.height - 2)] { tap(at: CGPoint(x: f.minX + dx, y: f.minY + dy)); usleep(700_000); say("AREA inside \(homes)") }
            tap(at: CGPoint(x: f.maxX + 6, y: f.midY)); usleep(500_000); say("AREA outside \(homes)")
            sleep(2)
            keep("after-L", around(f))
            openFromItsCard(.talkingMachine); showTheBar()
            keep("reader-L", around(atRest(app.readerLogo)))
            say("TREE reader \(app.readerLogo.label) \(app.readerLogo.frame) pieces \(app.readerLogo.descendants(matching: .any).count)")
        }
        launch()
        openExperiment("mirror-search")
        let e = atRest(app.readerLogo)
        keep("experiment-L", CGRect(x: 0, y: 0, width: min(window.width, 420), height: e.maxY + 8))
        say("TREE experiment \(app.readerLogo.label) \(e)")
        let film = watching(after: 0.4) { move(from: CGPoint(x: e.midX, y: e.midY), to: CGPoint(x: e.midX + 20, y: e.midY + 220), rest: 0.9) }
        strip("experiment-press", film, CGRect(x: 0, y: max(0, e.minY - 4), width: min(window.width, e.maxX + 60), height: e.height + 8))
        sleep(1); keep("experiment-after", CGRect(x: 0, y: 0, width: min(window.width, 420), height: e.maxY + 8))
        XCTFail("the pictures are kept")
    }

    func testThePress() {
        ToolWaits.off()
        launch()
        let f = atRest(logo), rest = settledLook(around(f)), room = CGRect(x: 0, y: max(0, f.minY - 4), width: min(window.width, f.maxX + 60), height: f.height + 8), mid = CGPoint(x: f.midX, y: f.midY)
        func still(_ what: String) { say("STILL \(what): \(String(format: "%.4f", settledLook(around(f)).differs(from: rest))) homes \(homes) told \(juggles)") }
        // Quick taps.
        var film = watching(after: 1.1) { tap(at: mid) }
        say("QUICK one tap, tops \(film.map { String(format: "%.3f", tops(f, $0)) })")
        strip("quick", film, room); sleep(1); still("after one tap")
        film = watching(after: 1.1) { for _ in 0..<5 { tap(at: mid) } }
        say("QUICK five taps, tops \(film.map { String(format: "%.3f", tops(f, $0)) })")
        sleep(1); still("after five more")
        // Held for two seconds from rest, then a press held through a whole juggle.
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: mid.x, dy: mid.y)).press(forDuration: 2); sleep(2); still("after a long press")
        tap(at: mid)
        film = watching(after: 0.3) { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: mid.x, dy: mid.y)).press(forDuration: 1.6) }
        strip("through", film, room); sleep(2); still("after a tap and a press through its juggle")
        // Slides off down and to the side, as a scroll that begins on it.
        let before = homes
        film = watching(after: 0.5) { move(from: mid, to: CGPoint(x: mid.x + 20, y: mid.y + 220), rest: 0.3) }
        strip("slide", film, room); still("after a slide off, \(homes - before) more homes")
        // The app leaves the front, and the device turns, with the finger on the name.
        func during(_ act: @escaping @Sendable () -> Void) {
            DispatchQueue.global().asyncAfter(deadline: .now() + 1.2, execute: act)
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: mid.x, dy: mid.y)).press(forDuration: 2.5)
        }
        during { DispatchQueue.main.async {}; XCUIDevice.shared.orientation = .landscapeLeft }
        sleep(1); turn(.portrait); still("after a turn under the finger")
        during { XCUIDevice.shared.press(.home) }
        sleep(1); app.activate(); _ = app.wait(for: .runningForeground, timeout: 10); sleep(1); still("after another app under the finger")
        // In the reader and in another tab: the screen goes away with the name down.
        openFromItsCard(.talkingMachine); showTheBar()
        let r = atRest(app.readerLogo)
        film = watching(after: 1.4) { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: r.midX, dy: r.midY)).press(forDuration: 0.4) }
        strip("reader", film, room); sleep(1); still("Home after the reader's name")
        goTo("Latest"); let l = atRest(inFront(app.buttons.matching(identifier: "bar-title"))), was = settledLook(around(l))
        film = watching(after: 1.2) { tap(at: CGPoint(x: l.midX, y: l.midY)) }
        strip("latest", film, CGRect(x: 0, y: max(0, l.minY - 4), width: room.width, height: room.height))
        goTo("Latest"); say("STILL Latest's own again: \(settledLook(around(l)).differs(from: was))"); goTo("Home"); still("Home after Latest's")
        XCTFail("the pictures are kept")
    }

    func testHeldPictures() {
        ToolWaits.off()
        func held(_ what: String, _ p: CGPoint, _ r: CGRect) {
            let film = watching { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)).press(forDuration: 1.8) }
            keep(what, r, of: film[max(0, film.count * 2 / 3)])
        }
        for (what, size, more) in [("L", "L", []), ("XXXL", "XXXL", []), ("pale", "L", ["-uiTestingReduceMotion"]), ("air-L", "L", ["-uiTestingJuggleAt", "390"]), ("air-XXXL", "XXXL", ["-uiTestingJuggleAt", "300"])] as [(String, String, [String])] {
            launch(.fresh, more, textSize: size)
            let f = atRest(logo), p = CGPoint(x: f.minX + 14, y: f.midY)
            if what.hasPrefix("air") { tap(at: p); usleep(900_000) }
            held("held-\(what)", p, CGRect(x: 0, y: 0, width: min(window.width, 420), height: f.maxY + 6))
            if what == "pale" { sleep(1); keep("pale-after", CGRect(x: 0, y: 0, width: min(window.width, 420), height: f.maxY + 6)) }
        }
        if isPad {
            launch(.fresh, ["-uiTestingJuggleAt", "390"])
            makeTheWindowSmall()
            let f = logo.frame, w = window, p = CGPoint(x: f.minX + 14, y: f.midY), r = CGRect(x: w.minX - 6, y: w.minY - 6, width: w.width, height: f.maxY - w.minY + 12)
            held("small", p, r); usleep(500_000)
            held("small-air", p, r)
        }
        XCTFail("the pictures are kept")
    }
}
