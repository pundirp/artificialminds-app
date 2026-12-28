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

    private func top(_ what: String) {
        knownWindow = nil
        let f = logo.frame, w = window
        keep(what, CGRect(x: max(0, w.minX - 6), y: max(0, w.minY - 6), width: min(w.width, 430), height: f.maxY - max(0, w.minY - 6) + 6))
    }

    func testTheNameAtRestAndAtTheEdges() {
        ToolWaits.off()
        // A tap on the bar's name while the opening plays: the opening ends, and the juggle comes after it.
        launch(.fresh, ["-uiTestingJuggleAt", "300"])
        let at = atRest(logo), spot = CGPoint(x: at.minX + 14, y: at.midY)
        launch(.fresh, ["-uiTestingForce", "OPENING,SLOWOPENING", "-uiTestingJuggleAt", "300"])
        keep("opening-before", window)
        tap(at: spot)
        usleep(300_000)
        keep("opening-after", window)
        if isPad {
            launch(.fresh, ["-uiTestingJuggleAt", "390"])
            press()
            makeTheWindowSmall()
            top("resized-in-the-middle")
            sleep(17)
            top("resized-at-the-end")
            press()
            usleep(1_200_000)
            top("small-middle")
            sleep(17)
            top("small-end")
        } else {
            launch(.fresh, ["-uiTestingJuggleAt", "390"])
            turn(.landscapeLeft)
            press()
            usleep(1_200_000)
            keep("turned-middle", CGRect(origin: .zero, size: XCUIScreen.main.screenshot().image.size))
            turn(.portrait)
            top("turned-back-in-the-middle")
            sleep(16)
            top("turned-back-at-the-end")
        }
        XCTFail("the pictures are kept")
    }
}
