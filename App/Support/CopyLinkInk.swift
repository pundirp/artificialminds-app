import SwiftUI
import AMCore

/// Copy link's icon in the share panel, drawn as lines, as the website draws it (its COPY_SVG). Each time a link has been copied the chain
/// goes onto a red clipboard, stays there and comes back (CopyLinkMotion). The copy itself waits for nothing.
struct CopyLinkInk: View {
    var size: CGFloat = 24
    /// How often a link was copied.
    var copies: Int
    @State private var show = CopyLinkMotion.Show()
    @State private var moves = false
    /// The clip comes from over the icon's square, and the board dips under its foot, as on the website: a canvas cuts what lies outside it.
    private static let air: CGFloat = 4

    private static func now(_ date: Date = Date()) -> Double { date.timeIntervalSinceReferenceDate * 1000 }

    var body: some View {
        TimelineView(.animation(paused: !moves)) { moment in
            Canvas { g, _ in
                draw(moves ? show.pose(at: Self.now(moment.date), still: InkPlay.still) : .rest, in: g, size / 128)
            }
        }
        .frame(width: size + 2 * Self.air, height: size + 2 * Self.air)
        .padding(-Self.air)
        .transaction { $0.animation = nil }
        .accessibilityHidden(true)
        .task(id: copies) {
            guard copies > 0 else { return }
            let still = InkPlay.still
            show.tap(at: Self.now(), still: still)
            if !still { InkPlay.note("am-copy-link", Int(show.over - Self.now())) }
            moves = true
            try? await Task.sleep(for: .milliseconds(show.over - Self.now() + 50))
            if !Task.isCancelled { moves = false }
        }
    }

    private func draw(_ p: CopyLinkMotion.Pose, in ground: GraphicsContext, _ k: CGFloat) {
        var g = ground
        if moves { InkPlay.drawn += 1 }
        g.translateBy(x: Self.air, y: Self.air)
        g.scaleBy(x: k, y: k)
        g.translateBy(x: 0, y: p.dip)
        func line(_ path: Path, _ colour: Color, _ width: Double, in g: GraphicsContext) {
            g.stroke(path, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
        if p.board > 0 {
            for half in Self.board { line(half.trimmedPath(from: 0, to: p.board), Theme.red, CopyLinkMotion.line, in: g) }
        }
        if p.clear > 0 {
            var over = g
            over.opacity = p.clear
            over.translateBy(x: 0, y: p.clip)
            line(Self.clip, Theme.red, CopyLinkMotion.line, in: over)
        }
        let m = CopyLinkMotion.middle
        g.translateBy(x: m.x, y: m.y + p.lift)
        g.scaleBy(x: p.scale, y: p.scale)
        g.translateBy(x: -m.x, y: p.fall - m.y)
        // The chain goes from ink to red.
        let colour = p.red == 0 ? Theme.ink : p.red == 1 ? Theme.red : Theme.ink.mix(with: Theme.red, by: p.red, in: .device)
        for link in Self.chain { line(link, colour, p.line, in: g) }
    }

    /// The board's left half and its right half, each from the top down to the middle of its foot.
    private static let board: [Path] = [false, true].map { right in
        func x(_ v: Double) -> Double { right ? 128 - v : v }
        return Path { p in
            p.move(to: CGPoint(x: x(44), y: 18))
            p.addLine(to: CGPoint(x: x(27), y: 18))
            p.addRelativeArc(center: CGPoint(x: x(27), y: 27), radius: 9, startAngle: .degrees(-90), delta: .degrees(right ? 90 : -90))
            p.addLine(to: CGPoint(x: x(18), y: 115))
            p.addRelativeArc(center: CGPoint(x: x(27), y: 115), radius: 9, startAngle: .degrees(right ? 0 : 180), delta: .degrees(right ? 90 : -90))
            p.addLine(to: CGPoint(x: 64, y: 124))
        }
    }

    private static let clip = Path(roundedRect: CGRect(x: 44, y: 6, width: 40, height: 22), cornerSize: CGSize(width: 6, height: 6), style: .circular)

    /// The two links, each a line, half a turn, a line and a quarter of a turn, as the website's path has them.
    private static let chain: [Path] = [
        link([(60.4, 38.1), (75.9, 22.1)], (89.967, 36.597, -134.14, 176.47), (84.2, 71.5), (69.686, 57.45, 44.07, 99.66)),
        link([(67.3, 90.1), (51.8, 106.1)], (37.733, 91.603, 45.86, 176.47), (43.6, 56.7), (58.057, 70.808, -135.7, 99.22))]

    private typealias Arc = (x: Double, y: Double, from: Double, by: Double)
    private static func link(_ start: [(Double, Double)], _ bow: Arc, _ far: (Double, Double), _ hook: Arc) -> Path {
        func turn(_ p: inout Path, _ a: Arc) {
            p.addRelativeArc(center: CGPoint(x: a.x, y: a.y), radius: 20.2, startAngle: .degrees(a.from), delta: .degrees(a.by))
        }
        return Path { p in
            p.addLines(start.map { CGPoint(x: $0.0, y: $0.1) })
            turn(&p, bow)
            p.addLine(to: CGPoint(x: far.0, y: far.1))
            turn(&p, hook)
        }
    }
}
