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

    private func press(_ p: CGPoint, _ seconds: Double) { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)).press(forDuration: seconds) }

    func testAtRest() {
        ToolWaits.off()
        for how in ["AS-IT-IS", "PLAINREST"] {
            for size in ["XS", "S", "L", "XL", "XXXL"] {
                launch(.fresh, ["-uiTestingForce", how], textSize: size)
                let f = atRest(logo)
                keep("\(how) \(size)", around(f))
                guard size == "L" else { continue }
                let film = watching(after: 0.6) { move(from: CGPoint(x: f.midX, y: f.midY), to: CGPoint(x: f.midX + 20, y: f.midY + 220), rest: 0.5) }
                strip("strip-\(how)", film, CGRect(x: 0, y: max(0, f.minY - 4), width: f.maxX + 20, height: f.height + 8))
                sleep(1); keep("\(how) after", around(f))
            }
        }
        XCTFail("the pictures are kept")
    }

    /// The name is down as its screen goes away.
    func testThePress() {
        ToolWaits.off()
        launch()
        let f = atRest(logo), rest = settledLook(around(f)), room = CGRect(x: 0, y: max(0, f.minY - 4), width: min(window.width, f.maxX + 60), height: f.height + 8)
        func still(_ what: String) { say("STILL \(what): \(String(format: "%.4f", settledLook(around(f)).differs(from: rest))) homes \(homes) told \(juggles)") }
        openFromItsCard(.talkingMachine); showTheBar()
        let r = atRest(app.readerLogo)
        var film = watching(after: 1.4) { press(CGPoint(x: r.midX, y: r.midY), 0.4) }
        strip("reader", film, CGRect(x: 0, y: 0, width: room.width, height: room.maxY)); sleep(1); still("Home after the reader's name")
        goTo("Latest")
        let l = atRest(inFront(app.buttons.matching(identifier: "bar-title"))), was = settledLook(around(l))
        film = watching(after: 1.2) { tap(at: CGPoint(x: l.midX, y: l.midY)) }
        strip("latest", film, room); sleep(1); still("Home after Latest's name")
        goTo("Latest"); say("STILL Latest's own again: \(settledLook(around(l)).differs(from: was))")
        goTo("Home"); still("Home again")
        XCTFail("the pictures are kept")
    }

    /// The device turns, and then the app leaves the front, with the finger on the name.
    func testHeldPictures() {
        ToolWaits.off()
        launch()
        let f = atRest(logo), rest = settledLook(around(f)), mid = CGPoint(x: f.midX, y: f.midY)
        func still(_ what: String) { say("STILL \(what): \(String(format: "%.4f", settledLook(around(f)).differs(from: rest))) homes \(homes) told \(juggles)") }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { XCUIDevice.shared.press(.home) }
        press(mid, 3)
        sleep(1); say("STATE after the home press \(app.state.rawValue)")
        app.activate(); _ = app.wait(for: .runningForeground, timeout: 10); sleep(2); still("after the app left the front under the finger")
        keep("away", around(f))
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { XCUIDevice.shared.orientation = .landscapeLeft }
        press(mid, 3)
        sleep(1); knownWindow = nil; say("STATE after the turn \(window)")
        turn(.portrait); still("after a turn under the finger"); keep("turned", around(f))
        XCTFail("the pictures are kept")
    }
}
