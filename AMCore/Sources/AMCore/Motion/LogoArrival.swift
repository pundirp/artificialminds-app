import Foundation

/// Three holes in the red television become the three dots of the name.
public enum LogoArrival {
    // Preserve the old landing times in drawing coordinates, skipping the single drop.
    public static let rate = 1.4, cameraRate = 2.4, takeoff = 600.0
    public static let milliseconds = 1280.0
    public static let drawing = 1024.0
    /// The three holes, from the drawing's middle, and how far each reaches from its own.
    static let holes: [(x: Double, y: Double)] = [(-109, 391), (0, 357), (109, 391)], hole = 33.0
    /// The eyes are a piece of the drawing of their own: this part of it, in pictures 1 to 16. The drawing itself has them at rest.
    public static let eyes = (x: 166.0, y: 255.0, width: 692.0, height: 338.0), looks = 16

    /// Where the drawing lies in the window: its middle and its side, in points.
    public struct Television: Equatable, Sendable {
        public var x, y, side: Double
        public var unit: Double { side / LogoArrival.drawing }
        /// The middle hole's own middle, where the white begins.
        public var hole: (x: Double, y: Double) { (x + LogoArrival.holes[1].x * unit, y + LogoArrival.holes[1].y * unit) }
    }

    /// `toward`: the middle of the drop that follows. The picture moves to the holes from side to side by it, and up and down to 47
    /// hundredths of the window.
    public static func television(at ms: Double, width: Double, height: Double, toward x: Double) -> Television {
        let near = LogoOpening.portion(ms, 490, 1030), wide = min(width * 1.24, height * 1.09) * 1.06
        let side = mix(wide * (0.94 + 0.06 * LogoOpening.portion(ms, 0, 180)), min(wide * 1.16, width * 2.25), near)
        return Television(x: mix(width / 2, x, near), y: mix(height * 0.49, height * 0.47 - side * holes[1].y / drawing, near), side: side)
    }

    /// Which picture of the eyes stands: 0 is the drawing's own.
    public static func look(at ms: Double) -> Int { min(looks, max(0, Int(((ms - 105) / 25).rounded()))) }

    /// How far the white reaches from the middle hole. From `white` on it is all there is.
    public static func iris(at ms: Double, width: Double, height: Double) -> Double { (width * width + height * height).squareRoot() * LogoOpening.portion(ms, 710, white) }
    public static let white = 1110.0

    /// The drawing's edges go over into plain red, so that none shows in a window that is taller or wider than it: from the first place, where
    /// it is all red, to the second, where it is all drawing.
    public static let above = (32.0, 81.0), below = (984.0, 934.0), left = (18.0, 85.0), right = (1006.0, 939.0)
    /// Its sides alone may lie outside the window. The red then has no place in the window.
    public static func sidesShow(_ t: Television, width: Double) -> Bool {
        t.x - t.side / 2 + left.1 * t.unit > 0 || t.x - t.side / 2 + right.1 * t.unit < width
    }

    public static let inked = 670.0
    public static func ink(at ms: Double) -> Double { LogoOpening.portion(ms, inked, 710) }
    public struct Dot: Equatable, Sendable { public var x, y, reach: Double }

    public static func dots(at ms: Double, in t: Television) -> [Dot] {
        let r = mix(hole, 19, LogoOpening.portion(ms, 940, 1250))
        return holes.map { Dot(x: t.x + $0.x * t.unit, y: t.y + $0.y * t.unit, reach: r * t.unit) }
    }

    /// Start each flight in its own hole. Use the existing rebound and stem response from impact on.
    public static func flights(at ms: Double, width: Double, height: Double, name: LogoOpening.Place) -> [LogoOpening.Drop] {
        let time = max(takeoff, ms)
        let original = LogoOpening.drops(at: time)
        if time >= 1357 { return original }
        let t = television(at: milliseconds, width: width, height: height, toward: name.x)
        let starts = dots(at: milliseconds, in: t)
        let k = 2203 / name.width
        return original.indices.map { i in
            let hit = [0.670, 0.714, 0.683][i] * 1900
            guard time < hit else { return original[i] }
            let q = (time - takeoff) / (hit - takeoff)
            let p = LogoOpening.portion(q, 0, 1)
            let a = starts[i], end = LogoOpening.drops(at: hit)[i]
            let x = mix(1101.5 + (a.x - name.x) * k, end.x, p)
            let y = mix(138 + (a.y - name.y) * k, end.y, q)
            let lift = min([472.0, 646, 509][i], height * k * 0.31)
            let rise = 4 * q * (1 - q) * lift
            let squash = LogoOpening.portion(q, 0.88, 1)
            let radius = mix(a.reach * k, 58, p)
            return LogoOpening.Drop(x: x, y: y - rise, rx: mix(radius, end.rx, squash), ry: mix(radius, end.ry, squash))
        }
    }

    private static func mix(_ a: Double, _ b: Double, _ part: Double) -> Double { a + (b - a) * part }
}
