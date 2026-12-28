import Foundation

/// The app's opening, "One becomes three" (Astra, approved by the owner on 26 December 2026): on a cold launch into Home a drop
/// falls, splits into three, and the three become the dots of the app's drawn name, which then moves up to its place in the bar.
/// This file has the times and the geometry, ported from Astra's opening.js number for number; App/Support/Opening.swift paints it.
/// Since 28 December 2026 each i gives way under its dot (number 03 of her ten movements, 03-opening.js and OpeningCatch.swift).
///
/// The name is a drawing of 2203 by 276, and x and y are places in it. A time is in milliseconds from the first picture.
public enum LogoOpening {
    public static let milliseconds = 2560.0
    /// The middle of each of the three dots at rest. All three lie 53 down and reach 23 from their middle.
    public static let dots: [Double] = [547, 981, 1664]
    public static let line = 53.0, reach = 23.0
    /// Where the letters of those three i's start. The second i of "Artificial" is joined to its f and has no dot of its own.
    public static let letters: [Double] = dots.map { $0 - 38 }

    /// A drop, by its middle and how far it reaches sideways and up.
    public struct Drop: Equatable, Sendable {
        public var x, y, rx, ry: Double
        /// How much larger than the dot at rest it is drawn. Never smaller, so no dot is ever tiny.
        public var wide: Double { max(1, rx / reach) }
        public var tall: Double { max(1, ry / reach) }
    }

    public static func drops(at ms: Double) -> [Drop] {
        let t = unit(ms / 1900)
        // From here on the reference has the three dots of the drawing itself.
        return dots.indices.map { j in
            var d = t >= 0.958 ? Drop(x: dots[j], y: line, rx: reach, ry: reach) : drop(j, t)
            d.y += give(j, at: ms).down
            return d
        }
    }

    /// How an i takes its dot. `down` is how far the dot sinks with it, and the i, which keeps its foot where it is, gets as much
    /// shorter and a little wider.
    public struct Give: Equatable, Sendable {
        public var down: Double
        public var wide: Double { 1 + 0.002 * down }
        public var tall: Double { 1 - down / 161 }
    }
    /// The foot of the three i's: how far down the drawing they stand.
    public static let foot = 260.0

    /// The i under dot `j`. It gives as the dot first lands, at 1273, 1356.6 and 1297.7 milliseconds, springs back a little past its
    /// height, and gives about half as much the second time. All three stand still before the name moves.
    public static func give(_ j: Int, at ms: Double) -> Give {
        let dt = ms - [0.670, 0.714, 0.683][j] * 1900
        func rise(_ a: Double, _ b: Double) -> Double { 0.5 - 0.5 * cos(Double.pi * unit((dt - a) / (b - a))) }
        func beat(_ a: Double, _ b: Double, _ c: Double) -> Double { rise(a, b) - rise(b, c) }
        let first = 34 * beat(-24, 43, 115) - 10 * beat(58, 126, 200)
        return Give(down: first + 15 * beat(289, 345, 404) - 4 * beat(360, 416, 468))
    }

    /// One drop at `t`, from 0 to 1 of the first 1,900 milliseconds: opening.js, bubble().
    static func drop(_ j: Int, _ t: Double) -> Drop {
        let start = 0.316, span = [0.354, 0.398, 0.367][j], hit = start + span, second = hit + 0.164
        let q = unit((t - start) / span), v = unit((t - hit) / 0.164), w = unit((t - second) / 0.079)
        let fall = unit(t / 0.259), left = (1 - fall) / 0.08
        let f = fall < 0.92 ? fall : 1 - 0.08 * left * left * (2 - left)
        let part = portion(t, 0.284, 0.424)
        let rise = flight(q) * [472, 646, 509][j] + flight(v) * [101, 145, 111][j] + flight(w) * [22, 34, 26][j]
        let floor = 76 + 245 * (1 - portion(q, 0, 1)) - 774 * (1 - f * f)
        // What a drop has over the dot at rest: it alone stretches, and each rebound takes a little of it.
        var excess = 157 - 74 * part - 48 * portion(q, 0.37, 1)
        excess -= 24 * portion(v, 0.035, 1) + 11 * portion(w, 0.02, 1)
        var tall = 1 + 0.17 * pulse(t, 0, 0.218, 0.276) - 0.39 * pulse(t, 0.218, 0.287, 0.369)
        tall += 0.22 * pulse(t, 0.318, 0.389, 0.504) - 0.052 * pulse(q, 0.33, 0.5, 0.69)
        tall += 0.19 * pulse(q, 0.59, 0.902, 1) - 0.41 * pulse(t, hit - 0.026, hit, hit + 0.039)
        tall += 0.13 * pulse(v, 0, 0.24, 0.5) - 0.32 * pulse(t, second - 0.024, second, second + 0.028)
        let ry = reach + excess * tall, way = 1 - q * q * (2 - q)
        let drift = 0.5 * part + 0.5 * (1 - way * way)
        return Drop(x: 1101 + (dots[j] - 1101) * drift, y: floor - rise - ry, rx: reach + excess / tall, ry: ry)
    }

    /// The ink between two drops while they pull apart, as x, y, x, y: a start, a curve of two parts along the top, the corner under
    /// its end, and two parts back along the foot. Nothing once they are apart: opening.js, neck().
    public static func neck(_ a: Drop, _ b: Drop) -> [Double] {
        let dx = b.x - a.x, d = dx / (a.rx + b.rx)
        guard d > 0.02, d < 1.38 else { return [] }
        let up = a.ry * 0.978, high = b.ry * 0.978, mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2
        let r = min(up, high) * (1 - portion(d, 0.38, 1.38)), s = dx * 0.21, k = s * 0.48
        return [a.x, a.y - up,
                a.x + s, a.y - up, mx - k, my - r, mx, my - r,
                mx + k, my - r, b.x - s, b.y - high, b.x, b.y - high,
                b.x, b.y + high,
                b.x - s, b.y + high, mx + k, my + r, mx, my + r,
                mx - k, my + r, a.x + s, a.y + up, a.x, a.y + up]
    }

    /// The opening's own time, `passed` after its first picture. It starts while the app still loads. When Home is not there by the
    /// time the name would leave the middle, the name waits there. `home`: when Home came, nil while it has not.
    public static func moment(_ passed: Double, home: Double?) -> Double {
        guard passed > whole else { return passed }
        guard let home else { return whole }
        return max(whole, passed - max(0, home - whole))
    }
    static let whole = 2000.0
    /// From here on the name moves up to the bar and the white draws up behind it.
    public static let lifts = 2010.0

    /// How clearly the letters show, and all of the opening against the screen under it.
    public static func letters(at ms: Double) -> Double { portion(unit(ms / 1900), 0.505, 0.695) }
    public static func clear(at ms: Double) -> Double { 1 - portion(ms, 2510, 2560) }

    /// Where the name stands: its middle and its width, in points.
    public struct Place: Equatable, Sendable {
        public var x, y, width: Double
        public init(x: Double, y: Double, width: Double) { self.x = x; self.y = y; self.width = width }
        /// `part` of the way to another place.
        public func toward(_ o: Place, _ part: Double) -> Place {
            Place(x: x + (o.x - x) * part, y: y + (o.y - y) * part, width: width + (o.width - width) * part)
        }
    }

    /// The name's place on its way. `column` is what Home has of the window from side to side, `height` the window's height, and
    /// `home` the name's place in Home's bar.
    public static func place(at ms: Double, column: ClosedRange<Double>, height: Double, home: Place) -> Place {
        let across = column.upperBound - column.lowerBound, p = portion(ms, 2010, 2520)
        let wide = min(across * 0.77, max(home.width * 1.42, across * 0.54))
        func way(_ from: Double, _ to: Double) -> Double { from + (to - from) * p }
        return Place(x: way((column.lowerBound + column.upperBound) / 2, home.x), y: way(height * 0.47, home.y), width: way(wide, home.width))
    }

    /// The white over Home: whole down to `foot`, gone `fade` points further, and `clear` of it left. It draws up behind the name.
    public static func veil(at ms: Double, height: Double, name: Place) -> (foot: Double, fade: Double, clear: Double) {
        let under = name.y + name.width * 0.085 + height * 0.018
        return (height + (under - height) * portion(ms, 2010, 2230), height * 0.11, 1 - portion(ms, 2430, 2520))
    }

    // The timing functions of opening.js.
    static func unit(_ x: Double) -> Double { min(1, max(0, x)) }
    public static func portion(_ x: Double, _ a: Double, _ b: Double) -> Double {
        let u = unit((x - a) / (b - a))
        return u * u * (3 - 2 * u)
    }
    private static func pulse(_ t: Double, _ a: Double, _ b: Double, _ c: Double) -> Double { portion(t, a, b) * (1 - portion(t, b, c)) }
    /// A thrown thing's height. Its short curved ends keep the speed even where it leaves the ground and lands.
    private static func flight(_ q: Double) -> Double {
        let f = min(q, 1 - q), w = 0.065
        let u = f < w ? f * f * (2 * w - f) / (w * w) : f
        return 4 * u * (1 - u)
    }
}
