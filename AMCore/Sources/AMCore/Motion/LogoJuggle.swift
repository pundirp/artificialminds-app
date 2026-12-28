import Foundation

/// The juggle of the drawn name in Home's bar, after a tap on the logo (number 02 of Astra's ten movements, the website's header): the
/// three dots change places while each i leans into its throw and gives as a dot lands on it. The other letters keep still. The
/// numbers are those of `juggle` and `flex` in Astra's 01-02-header.js. The name is the drawing of 2203 by 276 that LogoOpening
/// describes, with the same dots and the same foot. A time is in milliseconds.
public enum LogoJuggle {
    public static let milliseconds = 784.0
    /// The dots fly from 64 to 704. An i bends before that and settles after it.
    static let fly = 64.0, flight = 640.0
    private static let leaves = [0.22, 0.138, 0.078], lands = [0.762, 0.70, 0.82]

    /// A dot, by its middle and how much larger than at rest it is drawn.
    public struct Dot: Equatable, Sendable { public var x, y, wide, tall: Double }
    /// How an i stands: scaled about its foot, and leaning by `lean` to the side for each unit up from it.
    public struct Stem: Equatable, Sendable { public var wide, tall, lean: Double }

    /// `lift` below 1 takes that much off the height of the throws, where the bar has less room over the name.
    public static func dots(at ms: Double, lift: Double = 1) -> [Dot] {
        LogoOpening.dots.indices.map { j in
            let own = thrown(j, at: ms), with = carried(j, at: ms)
            return Dot(x: LogoOpening.dots[j] + own.x + with.x, y: LogoOpening.line + own.y * lift + with.y, wide: own.wide, tall: own.tall)
        }
    }

    /// The throw of dot `j` alone, from its own place: `juggle`. Once it is over each dot is back there, where the next one has just landed.
    static func thrown(_ j: Int, at ms: Double) -> Dot {
        let t = (ms - fly) / flight
        guard t >= 0, t < 1 else { return Dot(x: 0, y: 0, wide: 1, tall: 1) }
        let a = leaves[j], b = lands[j], u = LogoOpening.unit((t - a) / (b - a)), v = LogoOpening.unit((t - b) / (1 - b))
        let arc = 4 * u * (1 - u), hop = 4 * v * (1 - v), grow = (j == 2 ? 0.61 : 0.48) * arc
        func pulse(_ from: Double, _ to: Double) -> Double { let s = sin(Double.pi * LogoOpening.unit((t - from) / (to - from))); return s * s }
        let press = pulse(a - 0.08, a + 0.015) + pulse(b - 0.043, b + 0.052)
        return Dot(x: [434, 683, -1117][j] * u * (0.46 + 0.54 * u * (3 - 2 * u)), y: -[103, 108, 228][j] * arc - (j == 2 ? 25 : 16) * hop,
                   wide: 1 + grow + 0.33 * press, tall: 1 + grow + 0.19 * pulse(a, a + 0.22))
    }

    /// How far dot `j` goes with the i under it, as it leaves one and lands on the next: the second half of `flex`.
    static func carried(_ j: Int, at ms: Double) -> (x: Double, y: Double) {
        let b = beats(j, at: ms), way = j == 2 ? -1.0 : 1
        return (way * (-15 * b.wind + 12 * b.toss + 17 * b.land - 4 * b.spring), 32 * b.wind - 11 * b.toss + 27 * b.land - 6 * b.spring)
    }

    /// The i under dot `j`: it throws its own dot and catches the one that comes. The first half of `flex`.
    public static func stem(_ j: Int, at ms: Double) -> Stem {
        let from = (j + 2) % 3, own = beats(j, at: ms), its = beats(from, at: ms), way = j == 2 ? -1.0 : 1, comes = from == 2 ? -1.0 : 1
        let down = 32 * own.wind - 21 * own.toss + 30 * its.land - 8 * its.spring
        let side = way * (-15 * own.wind + 23 * own.toss) + comes * (19 * its.land - 5 * its.spring)
        return Stem(wide: 1 + down * 0.0027, tall: 1 - down / 161, lean: -side / 161)
    }

    private static func beats(_ j: Int, at ms: Double) -> (wind: Double, toss: Double, land: Double, spring: Double) {
        let t = ms - fly, off = leaves[j] * flight, on = lands[j] * flight
        func bump(_ middle: Double, _ reach: Double) -> Double {
            guard abs(t - middle) < reach else { return 0 }
            let c = cos((t - middle) * Double.pi / (2 * reach))
            return c * c
        }
        return (bump(off - 43, 70), bump(off + 20, 62), bump(on + 28, 63), bump(on + 87, 53))
    }
}
