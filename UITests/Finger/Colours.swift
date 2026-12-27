import UIKit
import XCTest

/// The colours on the screen, for what a place or a shade of grey cannot tell.
extension FingerCase {
    /// Reads on (negative) or back past the page's end, rests there for a second with the finger down, and gives the largest
    /// share of `part` that had a colour `holds` says yes to, in the pictures taken on the way.
    func mostOf(_ part: CGRect, whileDragging dy: CGFloat, _ holds: @escaping (Int, Int, Int) -> Bool) -> Double {
        final class Film: @unchecked Sendable {
            private let lock = NSLock()
            private var shots: [XCUIScreenshot] = [], over = false
            var isOver: Bool { lock.withLock { over } }
            func add(_ s: XCUIScreenshot) { lock.withLock { shots.append(s) } }
            func end() -> [UIImage] { lock.withLock { over = true; return shots.map(\.image) } }
        }
        let film = Film(), ended = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .userInitiated).async {
            while !film.isOver { film.add(XCUIScreen.main.screenshot()) }
            ended.signal()
        }
        drag(dy, hold: 1)
        let all = film.end()
        _ = ended.wait(timeout: .now() + 5)
        return all.map { share(of: part, in: $0, holds) }.max() ?? 0
    }

    /// A finger lands beside the middle of a thing, `up` points over it or `left` of it.
    func tapOver(_ e: XCUIElement, up: CGFloat = 0, left: CGFloat = 0, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        guard isThere(e, within: 10) else { return XCTFail("\(what): it is not there to tap", file: file, line: line) }
        let f = atRest(e)
        tap(at: CGPoint(x: f.midX - left, y: f.midY - up))
    }

    /// A finger rests on a word until the system selects it.
    func restOn(_ p: CGPoint) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)).press(forDuration: 1.2)
    }

    /// The share of a strip that has the sheets' hair line: the warm one of the cards and the fields, or the grey one between two rows.
    func hairLine(in strip: CGRect, warm: Bool = true) -> Double {
        share(of: strip) { r, g, b in abs(r - 217) < 8 && abs(g - (warm ? 208 : 217)) < 8 && abs(b - (warm ? 204 : 217)) < 8 }
    }

    /// The share of a part of the screen, as it is now, with a colour that `holds` says yes to (red, green, blue, 0 to 255).
    func share(of part: CGRect, _ holds: (Int, Int, Int) -> Bool) -> Double { share(of: part, in: XCUIScreen.main.screenshot().image, holds) }

    /// The same in a picture taken earlier. The screen's picture comes as the panel has it, so on its side the part lies turned in it.
    func share(of upright: CGRect, in shot: UIImage, _ holds: (Int, Int, Int) -> Bool) -> Double {
        let all = window
        guard let cg = shot.cgImage else { return 0 }
        let turned = (cg.width > cg.height) != (all.width > all.height), left = XCUIDevice.shared.orientation == .landscapeLeft
        let part = !turned ? upright : left ? CGRect(x: all.height - upright.maxY, y: upright.minX, width: upright.height, height: upright.width)
            : CGRect(x: upright.minY, y: all.width - upright.maxX, width: upright.height, height: upright.width)
        let w = Int(part.width), h = Int(part.height)
        guard w > 0, h > 0 else { return 0 }
        let k = CGFloat(cg.width) / max(1, turned ? all.height : all.width)
        var px = [UInt8](repeating: 0, count: w * h * 4)
        guard let cut = cg.cropping(to: CGRect(x: part.minX * k, y: part.minY * k, width: part.width * k, height: part.height * k)),
              let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return 0 }
        c.interpolationQuality = .none
        c.draw(cut, in: CGRect(x: 0, y: 0, width: w, height: h))
        let n = (0..<(w * h)).filter { holds(Int(px[$0 * 4]), Int(px[$0 * 4 + 1]), Int(px[$0 * 4 + 2])) }.count
        return Double(n) / Double(w * h)
    }
}
