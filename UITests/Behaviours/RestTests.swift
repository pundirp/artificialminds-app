import XCTest
import CryptoKit

/// Scratch, never merge: the bar's name at rest, for a comparison point by point, and in the middle of its juggle at the edges.
final class RestTests: FingerCase {
    private func keep(_ what: String, _ r: CGRect) {
        guard let cg = XCUIScreen.main.screenshot().image.cgImage else { return }
        let k = CGFloat(cg.width) / XCUIScreen.main.screenshot().image.size.width
        guard let cut = cg.cropping(to: CGRect(x: r.minX * k, y: r.minY * k, width: r.width * k, height: r.height * k)) else { return }
        let w = cut.width, h = cut.height
        var px = [UInt8](repeating: 0, count: w * h * 4)
        if let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
            c.draw(cut, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        let sum = SHA256.hash(data: Data(px)).prefix(6).map { String(format: "%02x", $0) }.joined()
        say("REST \(what): \(w)x\(h) \(sum) at \(r) in \(window)")
        let a = XCTAttachment(image: UIImage(cgImage: cut), quality: .original); a.name = what; a.lifetime = .keepAlways; add(a)
    }
    private var logo: XCUIElement { app.buttons["bar-title"].firstMatch }
    private func press() { logo.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)).tap() }

    func testTheNameAtRestAndAtTheEdges() {
        ToolWaits.off()
        for size in ["XS", "L", "XXXL", "AccessibilityXXXL"] {
            launch(textSize: size)
            let f = atRest(logo)
            keep("rest-\(size)", f.insetBy(dx: -4, dy: 0))
            if size == "L" {
                press()
                sleep(4)
                keep("after-L", f.insetBy(dx: -4, dy: 0))
                openFromItsCard(.talkingMachine)
                showTheBar()
                keep("reader-L", atRest(app.readerLogo).insetBy(dx: -4, dy: 0))
            }
        }
        for (size, ms) in [("XXXL", 300), ("L", 390)] {
            launch(.fresh, ["-uiTestingJuggleAt", "\(ms)"], textSize: size)
            let f = atRest(logo)
            press()
            usleep(1_500_000)
            keep("middle-\(size)-\(ms)", CGRect(x: 0, y: 0, width: min(window.width, 420), height: f.maxY + 6))
        }
        launch(.fresh, ["-uiTestingForce", "OPENING", "-uiTestingJuggleAt", "300"])
        keep("opening", window)
        if isPad {
            makeTheWindowSmall()
            launch(.fresh, ["-uiTestingJuggleAt", "390"])
            let f = atRest(logo), w = window
            press()
            usleep(1_500_000)
            keep("small-window", CGRect(x: w.minX, y: w.minY, width: min(w.width, 420), height: f.maxY - w.minY + 6))
        }
        XCTFail("the pictures are kept")
    }
}
