import Foundation

/// The press of the drawn name in the bars (Astra's ink stamp, 28 December 2026; the same on the website). Under a finger the whole name sinks,
/// shrinks a little and takes more ink. It stays down as long as the finger does and comes back past its place once. The numbers are those
/// of her ink-stamp.js. A time is in milliseconds, and an amount goes from 0, at rest, to 1, all the way down.
public enum InkStamp {
    /// All the way down the name stands lower by this share of its height,
    public static let sinks = 0.10
    /// is smaller by this share of its size,
    public static let shrinks = 0.033
    /// and its lines are thicker by this much, in the drawing of 2203 by 276 (LogoOpening).
    public static let ink = 8.0

    /// `t` after the finger came down on a name that stood at `from`. The first picture already shows a third of the way.
    public static func down(_ t: Double, from: Double) -> Double {
        let first = max(0.32, from), left = 1 - LogoOpening.unit(t / 61)
        return first + (1 - first) * (1 - left * left * left)
    }

    /// `t` after the finger left a name that stood at `from` and had been pressed for `held`: nil once it is at rest. A tap shorter than 53
    /// milliseconds still goes down first.
    public static func up(_ t: Double, from: Double, held: Double) -> Double? {
        let first = max(0, 53 - held), past = 0.035
        func smooth(_ x: Double) -> Double { x * x * (3 - 2 * x) }
        if t < first { return from + (0.94 - from) * smooth(t / first) }
        let f = (t - first) / 174, a = first > 0 ? 0.94 : from
        switch f {
        case ..<0.46: return a - (a + past) * smooth(f / 0.46)
        case ..<0.75: return -past + past * 1.21 * smooth((f - 0.46) / 0.29)
        case ..<1: return past * 0.21 * (1 - smooth((f - 0.75) / 0.25))
        default: return nil
        }
    }
}
