import SwiftUI
import ImageIO
import AMCore

/// Paints the television that the app's opening begins with. LogoArrival has its numbers, and Opening its time. It is a part of the
/// opening's picture: it has no clock, no delay and no gesture of its own.
struct GlossArrival: View {
    var ms: Double
    var pictures: GlossPictures?
    /// The drop that follows, as the opening draws it first.
    var drop: LogoArrival.Dot
    /// The red of the television's housing.
    static let red = Color(.sRGB, red: 0.735, green: 0, blue: 0)

    var body: some View {
        Canvas { context, size in
            let w = Double(size.width), h = Double(size.height), t = LogoArrival.television(at: ms, width: w, height: h, toward: drop.x)
            let page = Path(CGRect(origin: .zero, size: size)), k = t.unit
            func ring(_ x: Double, _ y: Double, _ reach: Double) -> Path { Path(ellipseIn: CGRect(x: x - reach, y: y - reach, width: 2 * reach, height: 2 * reach)) }
            if ms < LogoArrival.white {
                context.fill(page, with: .color(Self.red))
                let frame = CGRect(x: t.x - t.side / 2, y: t.y - t.side / 2, width: t.side, height: t.side)
                if let body = pictures?.body {
                    context.draw(body, in: frame)
                    if let eyes = pictures?.eyes(LogoArrival.look(at: ms)) {
                        let e = LogoArrival.eyes
                        context.draw(eyes, in: CGRect(x: frame.minX + e.x * k, y: frame.minY + e.y * k, width: e.width * k, height: e.height * k))
                    }
                    func fade(_ line: (Double, Double), down: Bool) {
                        func at(_ p: Double) -> CGPoint { down ? CGPoint(x: frame.midX, y: frame.minY + p * k) : CGPoint(x: frame.minX + p * k, y: frame.midY) }
                        context.fill(Path(frame), with: .linearGradient(Gradient(colors: [Self.red, Self.red.opacity(0)]), startPoint: at(line.0), endPoint: at(line.1)))
                    }
                    fade(LogoArrival.above, down: true)
                    fade(LogoArrival.below, down: true)
                    if LogoArrival.sidesShow(t, width: w) {
                        fade(LogoArrival.left, down: false)
                        fade(LogoArrival.right, down: false)
                    }
                }
                context.fill(ring(t.hole.x, t.hole.y, LogoArrival.iris(at: ms, width: w, height: h)), with: .color(Theme.paper))
            } else { context.fill(page, with: .color(Theme.paper)) }
            guard ms >= LogoArrival.inked else { return }
            // In the shape of the drop itself, which is not quite a circle, so that nothing changes where it takes over.
            let ink = Path { p in
                for d in LogoArrival.dots(at: ms, in: t, drop: drop) {
                    let r = d.reach / LogoOpening.reach
                    LogoInk.dot(in: &p, wide: r, tall: r) { CGPoint(x: d.x + $0, y: d.y + $1) }
                }
            }
            context.fill(ink, with: .color(Theme.ink.opacity(LogoArrival.ink(at: ms))))
        }
    }
}

/// The television's pictures, while the opening needs them: 18 MB once they are all unpacked. They are files of their own and not in the
/// app's catalogue, because the system keeps what it takes from there. The body is there at once, for the first picture of the app. The eyes
/// are unpacked beside the main thread, which loads Home at that time, and are there before they move.
@MainActor
final class GlossPictures {
    let body: Image?
    private var looks = [Image?](repeating: nil, count: LogoArrival.looks + 1)

    init() {
        body = Self.unpacked("gloss-body")
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            for n in 1...LogoArrival.looks {
                guard let picture = Self.unpacked("gloss-eyes-\(n)") else { continue }
                DispatchQueue.main.async { self?.looks[n] = picture }
            }
        }
    }

    /// The newest one that is there. Nil: the body's own.
    func eyes(_ look: Int) -> Image? { looks[...look].last { $0 != nil } ?? nil }

    nonisolated private static func unpacked(_ name: String) -> Image? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "jpg"), let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let picture = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return nil }
        return Image(decorative: picture, scale: 1)
    }
}
