import Foundation

/// Astra's icon motions (the owner, 23 December 2026): each icon moves once, on the tap that already does the job. This
/// file has their times and the drawing at each moment; the app paints it (App/Support/MovingInk.swift).
///
/// Every place is in the square of 128 by 128 that the icons are drawn in. A motion moves parts of the app's own drawing,
/// so at rest nothing differs from it. The four tabs move the filled drawing: a tapped tab is the chosen one.
public enum InkMotion: String, CaseIterable, Sendable {
    case settings = "am-settings", contents = "am-contents", openExternal = "am-open-external"
    case home = "am-home-current", latest = "am-latest-current", gallery = "am-gallery-current", experiments = "am-experiments-current"
    case down = "am-chevron-down", right = "am-chevron-right", left = "am-chevron-left"
    /// The picture viewer's long arrows.
    case next = "am-next", back = "am-back"
    /// Search in the bars: the website's own move, around the middle of the lens.
    case search = "am-search"
    /// Shown in the place of the viewer's three dots as a save starts: the icon of Save to Photos is in a menu, which has gone by then.
    case save = "am-download"

    public var milliseconds: Int {
        switch self {
        case .settings: 390
        case .experiments: 475
        case .gallery: 470
        case .latest: 380
        case .home: 450
        case .contents: 445
        case .openExternal: 360
        case .down, .right, .left: 310
        case .next, .back: 325
        case .search: 340
        case .save: 420
        }
    }

    /// The drawing at `t`, from 0 to 1. At both ends it is the drawing at rest, whole and in its place.
    public func steps(at t: Double) -> [InkStep] {
        guard t > 0, t < 1 else { return [.picture()] }
        switch self {
        case .settings:                                     // one tooth of eight, a little too far, and back into place
            return [.picture(move: .turn(47.8 * Ease.rise(t, 0, 0.73) - 2.8 * Ease.rise(t, 0.73, 1)))]
        case .contents:                                     // the three lines one after the other
            return (0..<3).flatMap { i -> [InkStep] in
                let late = 0.165 * Double(i), h = Ease.beat(t, late, late + 0.23, late + 0.63), y = Double(17 + 32 * i)
                return [.picture(part: .box(0, y, 30, 30), move: .shift(6 * h, 0)),
                        .picture(part: .box(30, y, 98, 30), move: .stretch(x: 1 - 8 * h / 98, about: 128, 0))]
            }
        case .openExternal:
            let p = Ease.beat(t), arrow = InkShape([57, 68, 57, 56, 76, 38, 76, 10, 118, 10, 118, 49, 90, 49, 70, 68])
            return [.picture(without: arrow), .picture(part: arrow, move: .shift(10 * p, -10 * p))]
        case .home:                                         // the door's free edge comes in toward its hinge at the left
            let f = Ease.beat(t, 0, 0.48, 1)
            return [.picture(), .line(3.4, [51, 81, 77 - 19 * f, 81 + 6 * f, 77 - 19 * f, 113 - 6 * f, 51, 113])]
        case .latest:                                       // the long hand is cut out of the black dial
            let hand = InkShape.box(66, 42, 36, 26), a = (-28 + 32 * Ease.beat(t, 0, 0.58, 1)) * .pi / 180
            return [.picture(), .ink(hand), .cut(5.6, [64, 64, 64 + 37 * cos(a), 64 + 37 * sin(a)])]
        case .gallery:
            let sun = InkShape.box(74, 35, 28, 28), p = Ease.beat(t)
            return [.picture(without: sun), .picture(part: sun, move: .shift(-19 * p, -5 * sin(.pi * p)))]
        case .experiments:                                  // one bubble goes up the neck and pops, the next one forms
            let up = Ease.rise(t, 0.02, 0.76)
            return [.picture(without: .box(66, 60, 15, 15)),
                    .dot(74 - 10 * up + 3 * sin(2 * .pi * up), 67 - 38 * up, 4.6 * (1 - Ease.rise(t, 0.59, 0.77))),
                    .dot(74, 67, 4.5 * Ease.rise(t, 0.69, 1))]
        case .down, .right, .left:
            let d = Ease.press(t), flat = 1 - 0.22 * d, wide = 1 + 0.1 * d
            return [.picture(move: self == .down ? .squash(wide, flat, 0, 15 * d) : .squash(flat, wide, (self == .left ? -15 : 15) * d, 0))]
        case .back:                                         // the head reaches, the far end stays
            let d = 12 * Ease.beat(t)
            return [.picture(part: .box(0, 0, 51, 128), move: .shift(-d, 0)),
                    .picture(part: .box(50, 0, 78, 128), move: .stretch(x: 1 + d / 78, about: 128, 0))]
        case .next:
            let d = 12 * Ease.beat(t)
            return [.picture(part: .box(0, 0, 78, 128), move: .stretch(x: 1 + d / 78, about: 0, 0)),
                    .picture(part: .box(77, 0, 51, 128), move: .shift(d, 0))]
        case .search:
            let a = t < 0.44 ? -20 * Ease.out(t / 0.44) : t < 0.78 ? -20 + 22 * Ease.inOut((t - 0.44) / 0.34) : 2 - 2 * Ease.rise(t, 0.78, 1)
            return [.picture(move: .turn(a, around: 53.5, 54.7))]
        case .save:                                         // a small picture falls in the arrow's stead, and the tray gives a little
            let arrow = InkShape.box(36, 12, 56, 78), fall = 44 * Ease.rise(t, 0.12, 0.55), give = 8 * Ease.beat(t, 0.5, 0.69, 0.88)
            func at(_ x: Double, _ y: Double) -> [Double] { [x, y + 8 + fall] }
            return [.strength(1 - Ease.rise(t, 0, 0.12) + Ease.rise(t, 0.78, 1)), .picture(part: arrow),
                    .strength(1), .picture(without: arrow, move: .shift(0, give)),
                    .strength(Ease.rise(t, 0, 0.12) - Ease.rise(t, 0.55, 0.72)),
                    .line(6, at(32, 0) + at(96, 0) + at(96, 52) + at(32, 52) + at(32, 0)),
                    .line(5, at(36, 44) + at(56, 24) + at(72, 40) + at(84, 28) + at(92, 40))]
        }
    }
}

extension InkMotion {
    /// Share while its panel is open: the arrow stands `units` higher and the tray stays.
    public static func share(raised units: Double) -> [InkStep] {
        guard units > 0 else { return [.picture()] }
        let arrow = InkShape([38, 6, 90, 6, 90, 42, 74, 42, 74, 84, 54, 84, 54, 42, 38, 42])
        return [.picture(without: arrow), .picture(part: arrow, move: .shift(0, -units))]
    }
}

/// The dots of the i's in the app's drawn name hop one after the other, as the website's (its `am-dot-hop`). The drawing is 2203
/// by 276 and has three i's with a dot: the second i of "Artificial" is joined to its f and has none.
public enum LogoHop {
    public static let milliseconds = 460
    /// Where the letters of the three i's start. Each dot reaches from 15 to 61 beside that and from 30.5 to 75.5 down.
    public static let letters: [Double] = [509, 943, 1626]

    /// How high a dot stands over its place at `t`, from 0 to 1 of the whole.
    public static func height(of dot: Int, at t: Double) -> Double {
        let own = (t * Double(milliseconds) - 60 * Double(dot)) / 340
        switch own {
        case ..<0, 1...: return 0
        case ..<0.38: return 64 * Ease.out(own / 0.38)
        case ..<0.76: return 64 * (1 - Ease.inOut((own - 0.38) / 0.38))
        case ..<0.87: return 8 * Ease.curve(0, 0, 0.58, 1, (own - 0.76) / 0.11)
        default: return 8 * (1 - Ease.curve(0.42, 0, 1, 1, (own - 0.87) / 0.13))
        }
    }
}

/// How a motion runs from 0 to 1 and back.
public enum Ease {
    /// 0 up to `a`, 1 from `b` on, and smooth between them.
    public static func rise(_ t: Double, _ a: Double = 0, _ b: Double = 1) -> Double {
        0.5 - 0.5 * cos(.pi * min(1, max(0, (t - a) / (b - a))))
    }
    /// The website's curves: quick at first, and slow at both ends.
    public static func out(_ t: Double) -> Double { curve(0.215, 0.61, 0.355, 1, t) }
    public static func inOut(_ t: Double) -> Double { curve(0.45, 0.05, 0.55, 0.95, t) }
    /// A style sheet's cubic-bezier.
    static func curve(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ t: Double) -> Double {
        guard t > 0 else { return 0 }
        guard t < 1 else { return 1 }
        func at(_ p: Double, _ q: Double, _ s: Double) -> Double { 3 * (1 - s) * (1 - s) * s * p + 3 * (1 - s) * s * s * q + s * s * s }
        var low = 0.0, high = 1.0
        while high - low > 0.00001 {
            let s = (low + high) / 2
            if at(x1, x2, s) < t { low = s } else { high = s }
        }
        return at(y1, y2, low)
    }
    /// There by `b` and back by `c`.
    public static func beat(_ t: Double, _ a: Double = 0, _ b: Double = 0.45, _ c: Double = 1) -> Double { rise(t, a, b) - rise(t, b, c) }
    /// A push and its spring back, a little past the place it came from.
    public static func press(_ t: Double) -> Double { beat(t, 0, 0.38, 0.86) - 0.13 * beat(t, 0.70, 0.87, 1) }
}

/// One stroke of a moment's drawing.
public enum InkStep: Equatable, Sendable {
    /// The icon's own drawing: all of it, or a part, or all but a part.
    case picture(part: InkShape? = nil, without: InkShape? = nil, move: InkMove = .none)
    /// A line through points (x, y, x, y), in ink or cut out of the ink.
    case line(Double, [Double]), cut(Double, [Double])
    case dot(Double, Double, Double)
    /// A part filled with ink.
    case ink(InkShape)
    /// How clearly all that follows shows, from 0 to 1.
    case strength(Double)
}

/// A part of the drawing, by its corners.
public struct InkShape: Equatable, Sendable {
    public var corners: [Double]
    public init(_ corners: [Double]) { self.corners = corners }
    public static func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> InkShape {
        InkShape([x, y, x + w, y, x + w, y + h, x, y + h])
    }
}

/// Where a part goes: x' = a x + c y + tx, y' = b x + d y + ty.
public struct InkMove: Equatable, Sendable {
    public var a = 1.0, b = 0.0, c = 0.0, d = 1.0, tx = 0.0, ty = 0.0
    public static let none = InkMove()
    public static func shift(_ x: Double, _ y: Double) -> InkMove { InkMove(tx: x, ty: y) }
    /// Around a point, the drawing's middle if none is given, clockwise, in degrees.
    public static func turn(_ degrees: Double, around x: Double = 64, _ y: Double = 64) -> InkMove {
        let r = degrees * .pi / 180, s = sin(r), k = cos(r)
        return InkMove(a: k, b: s, c: -s, d: k, tx: x - x * k + y * s, ty: y - x * s - y * k)
    }
    /// Shifted, then made wider or flatter around the drawing's middle.
    static func squash(_ x: Double, _ y: Double, _ dx: Double, _ dy: Double) -> InkMove {
        InkMove(a: x, d: y, tx: 64 + x * (dx - 64), ty: 64 + y * (dy - 64))
    }
    static func stretch(x: Double, about: Double, _ dx: Double) -> InkMove { InkMove(a: x, tx: about * (1 - x) + dx) }
    public func at(_ x: Double, _ y: Double) -> (x: Double, y: Double) { (a * x + c * y + tx, b * x + d * y + ty) }
}

/// The lens in the search field looks left and right when the last result goes (the owner's touch 28).
public struct LensGlance: Sendable {
    public static let milliseconds = 440
    private var last: Int?
    public init() {}

    /// Told of each finished search. True when there were results and now there are none.
    public mutating func looks(after status: SearchStatus) -> Bool {
        let count: Int?
        switch status {
        case .results(let total, _, _): count = total
        case .noMatch: count = 0
        case .quiet: return false                           // still being typed
        case .tooShort, .loading, .failed: count = nil
        }
        defer { last = count }
        return count == 0 && (last ?? 0) > 0
    }

    /// The pupil at `t`, from 0 to 1: how far it stands from the lens's middle, in radii of the lens, and how clearly it shows.
    public static func pupil(at t: Double) -> (x: Double, clear: Double) {
        guard t > 0, t < 1 else { return (0, 0) }
        let e = Ease.rise(t), marks: [(at: Double, x: Double, clear: Double)] =
            [(0, 0, 0), (0.23, -0.4, 1), (0.39, -0.4, 1), (0.64, 0.4, 1), (0.80, 0.4, 1), (1, 0, 0)]
        guard let next = marks.firstIndex(where: { $0.at >= e }), next > 0 else { return (0, 0) }
        let a = marks[next - 1], b = marks[next], k = (e - a.at) / (b.at - a.at)
        return (a.x + (b.x - a.x) * k, a.clear + (b.clear - a.clear) * k)
    }
}
