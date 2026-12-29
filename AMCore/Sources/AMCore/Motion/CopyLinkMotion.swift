import Foundation

/// The website's Copy link icon (its `.sp-chain`, 22 and 28 December 2026): once the link is copied the chain shrinks and lifts, a red
/// clipboard is drawn round it from the top, the chain drops onto the board and turns red, and the clip comes down on it. As the chain
/// lands, board and chain dip together. The app paints it (App/Support/CopyLinkInk.swift). Every place is in the icon's square of 128 by 128,
/// and every time is in milliseconds.
public enum CopyLinkMotion {
    /// One moment of the drawing.
    public struct Pose: Equatable, Sendable {
        /// The chain, around its own middle: how large, how far up, how far it has fallen inside itself, and how wide its line is.
        public var scale = 1.0, lift = 0.0, fall = 0.0, line = CopyLinkMotion.line
        /// From ink, 0, to red, 1.
        public var red = 0.0
        /// The board's two halves, drawn from the top: 0 nothing, 1 whole.
        public var board = 0.0
        /// The clip over its place, and how clearly it shows.
        public var clip = -9.0, clear = 0.0
        /// All of it, down.
        public var dip = 0.0

        public static let rest = Pose()
        public static let shown = Pose(scale: 0.7, lift: -6, fall: 27.9, line: 6.7, red: 1, board: 1, clip: 0, clear: 1)
        /// Where a point of the chain stands.
        public func chain(_ x: Double, _ y: Double) -> (x: Double, y: Double) {
            (CopyLinkMotion.middle.x + scale * (x - CopyLinkMotion.middle.x), CopyLinkMotion.middle.y + scale * (y + fall - CopyLinkMotion.middle.y) + lift + dip)
        }
    }

    public static let line = 4.7, middle = (x: 63.9, y: 64.1)
    /// Onto the board and settled, what it stays from the tap on, and back.
    public static let comes = 530.0, stays = 2000.0, goes = 240.0

    /// So long after the link was copied.
    public static func onto(_ t: Double) -> Pose {
        guard t > 0 else { return .rest }
        guard t < comes else { return .shown }
        let up = Ease.out(t / 160)
        var p = Pose(scale: 1 - 0.3 * up, lift: -6 * up, line: line + 2 * up)
        p.fall = 27.9 * Ease.curve(0.5, 0, 0.5, 1.3, (t - 160) / 240)
        p.red = Ease.curve(0.25, 0.1, 0.25, 1, (t - 240) / 100)
        p.board = Ease.out((t - 60) / 220)
        p.clip = -9 + 9 * Ease.curve(0.55, 0.055, 0.675, 0.19, (t - 340) / 120)
        p.clear = min(1, max(0, (t - 320) / 60))
        p.dip = dip((t - 295) / 235)
        return p
    }

    /// So long after it began to go back: the board is drawn away upward, and the chain grows into its place.
    public static func back(_ t: Double) -> Pose {
        guard t > 0 else { return .shown }
        guard t < goes else { return .rest }
        let down = 1 - Ease.out((t - 80) / 160), away = 1 - Ease.curve(0.42, 0, 1, 1, t / 100)
        var p = Pose(scale: 1 - 0.3 * down, lift: -6 * down, fall: 27.9 * down, line: line + 2 * down)
        p.red = 1 - Ease.curve(0.25, 0.1, 0.25, 1, (t - 80) / 120)
        p.board = 1 - Ease.curve(0.42, 0, 1, 1, t / 150)
        p.clip = -9 + 9 * away
        p.clear = away
        return p
    }

    /// The website's `am-board-catch`: down by 1.5 points at the icon's 24, back, a little over its place, and at rest.
    private static func dip(_ t: Double) -> Double {
        let marks: [(at: Double, y: Double)] = [(0, 0), (0.2511, 8), (0.53, 0), (0.6723, -2), (1, 0)]
        guard t > 0, let k = marks.firstIndex(where: { $0.at >= t }), k > 0 else { return 0 }
        let a = marks[k - 1], b = marks[k]
        return a.y + (b.y - a.y) * Ease.curve(0.42, 0, 0.58, 1, (t - a.at) / (b.at - a.at))
    }

    /// What the taps have asked for. A tap while the clipboard stands there takes it back first and plays it again. One while it still comes
    /// only keeps it there longer.
    public struct Show: Equatable, Sendable {
        /// When the last taking back that a tap asked for began, when the clipboard comes, and when it goes.
        var left = -Double.infinity, began = -Double.infinity, ends = -Double.infinity
        public init() {}

        /// `still`: with Reduce Motion the clipboard is there at once and goes at once.
        public mutating func tap(at now: Double, still: Bool = false) {
            if still || now >= over {
                left = -.infinity
                began = now
            } else if now >= began + comes {
                left = min(now, ends)
                began = left + goes
            }
            ends = max(now, began) + stays
        }

        /// When the icon is at rest again.
        public var over: Double { ends + goes }

        public func pose(at now: Double, still: Bool = false) -> Pose {
            if still { return now >= began && now < ends ? .shown : .rest }
            if now < began { return back(now - left) }
            return now < ends ? onto(now - began) : back(now - ends)
        }
    }
}
