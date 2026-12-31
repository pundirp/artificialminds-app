import Foundation

/// What comes before the drop of the app's opening (Astra's Gloss, asked for by the owner on 31 December 2026): the red television of the
/// app's icon fills the window, its eyes look up, the picture moves down to the three holes under its glass, white grows out of the
/// middle one, and the three holes meet as the drop that LogoOpening begins with. Astra's numbers, from her GlossArrival.swift;
/// App/Support/GlossArrival.swift paints it.
///
/// Her drawing of the television is 1024 by 1024. A time is in milliseconds from its first picture.
public enum LogoArrival {
    /// Advance the two existing timelines at a shared rate, preserving the landing curves.
    public static let rate = (1280.0 + LogoOpening.milliseconds) / 3000.0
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
        let side = mix(wide * (0.94 + 0.06 * LogoOpening.portion(ms, 0, 180)), min(wide * 1.82, width * 2.25), near)
        return Television(x: mix(width / 2, x, near), y: mix(height * 0.49, height * 0.47 - side * holes[1].y / drawing, near), side: side)
    }

    /// Which picture of the eyes stands: 0 is the drawing's own.
    public static func look(at ms: Double) -> Int { min(looks, max(0, Int(((ms - 105) / 25).rounded()))) }

    /// How far the white reaches from the middle hole. From `white` on it is all there is.
    public static func iris(at ms: Double, width: Double, height: Double) -> Double { (width * width + height * height).squareRoot() * LogoOpening.portion(ms, 835, white) }
    public static let white = 1120.0

    /// The drawing's edges go over into plain red, so that none shows in a window that is taller or wider than it: from the first place, where
    /// it is all red, to the second, where it is all drawing.
    public static let above = (32.0, 81.0), below = (984.0, 934.0), left = (18.0, 85.0), right = (1006.0, 939.0)
    /// Its sides alone may lie outside the window. The red then has no place in the window.
    public static func sidesShow(_ t: Television, width: Double) -> Bool {
        t.x - t.side / 2 + left.1 * t.unit > 0 || t.x - t.side / 2 + right.1 * t.unit < width
    }

    /// The ink in the three holes, which draws together into the drop: middle and reach, in points.
    public struct Dot: Equatable, Sendable { public var x, y, reach: Double
        public init(x: Double, y: Double, reach: Double) {
            self.x = x; self.y = y; self.reach = reach
        }
    }
    public static func dots(at ms: Double, in t: Television, drop: Dot) -> [Dot] {
        let join = LogoOpening.portion(ms, 1000, milliseconds)
        return holes.map { h in Dot(x: mix(t.x + h.x * t.unit, drop.x, join), y: mix(t.y + h.y * t.unit, drop.y, join), reach: mix(hole * t.unit, drop.reach, join)) }
    }
    public static let inked = 805.0
    public static func ink(at ms: Double) -> Double { LogoOpening.portion(ms, inked, 835) }

    private static func mix(_ a: Double, _ b: Double, _ part: Double) -> Double { a + (b - a) * part }
}
