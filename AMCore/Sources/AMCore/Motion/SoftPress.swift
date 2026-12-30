import Foundation

/// The app's own button: Astra's Soft Press, as the website has it (29 December 2026). This is the one place of its numbers in the app. They are
/// those of the website's soft-press.json (Fixtures/soft-press.json is a copy), and SoftPressTests names each that differs. When the button
/// changes on the site, take the new file, run that test and change what it names.
///
/// A time is in milliseconds. An amount goes from 0, at rest, to 1, all the way down.
public enum SoftPress {
    /// What follows the height of the face, in points.
    public struct Shape: Sendable, Equatable {
        /// Corners, the room beside, over and under the words, the letters, how far the words stand below the middle, and how far they dip.
        public var corner: Double, side: Double, ends: Double, text: Double, rest: Double, dip: Double

        public init(height h: Double) {
            func held(_ share: Double, _ least: Double, _ most: Double) -> Double { min(most, max(least, h * share)) }
            corner = held(0.19512, 6, 10)
            side = held(0.41463, 10, 24)
            ends = held(0.20732, 4, 12)
            text = held(0.41463, 13, .infinity)
            rest = held(0.0122, 0, 1)
            dip = held(0.05732, 1.2, 3.5)
        }
    }

    /// The line round the face, and what it gains while it is pressed or under a pointer.
    public static let line = 1.0, lineGains = 0.45
    /// How much of the button shows when it cannot be pressed, and while it is pressed with Reduce Motion.
    public static let disabled = 0.5, still = 0.68

    public enum Colour {
        public static let words: UInt32 = 0x222222
        public static let face: UInt32 = 0xffffff, faceActive: UInt32 = 0xfdf5f3
        /// The darker line of the button that leads on (the site's `am-primary`), which each of the app's buttons is.
        public static let line: UInt32 = 0x555555, lineActive: UInt32 = 0x111111
    }

    /// All the way down the face is narrower and lower by these shares, about a point near its foot, and so are the words about their middle.
    public static let faceNarrower = 0.012, faceLower = 0.104, pivot = 0.85, labelNarrower = 0.082, labelLower = 0.099

    /// How far down the face and the words are.
    public struct Amount: Sendable, Equatable {
        public var face: Double, label: Double
        public init(face: Double, label: Double) { self.face = face; self.label = label }
        public static let rest = Amount(face: 0, label: 0)
        /// The face keeps the look of a pressed one until it is nearly up again.
        public var looksPressed: Bool { face > 0.32 }
    }

    /// The way down, and all of the way back.
    public static let downTakes = 85.0, upTakes = 271.0

    /// `t` after the finger came down on a button that stood at `from`. The first picture already shows a part of the way.
    public static func down(_ t: Double, from: Amount = .rest) -> Amount {
        let a = max(0.18, from.face), c = max(0.14, from.label), left = 1 - min(1, max(0, t / downTakes))
        return Amount(face: a + (1 - a) * (1 - left * left * left), label: c + (1 - c) * (1 - left * left))
    }

    /// `t` after the button left its lowest place: nil once it is at rest. A finger that was quicker than the way down lets it finish first.
    public static func up(_ t: Double) -> Amount? {
        t >= upTakes ? nil : Amount(face: spring(t / 202, 0.19), label: spring((t - 16) / 255, 0.43))
    }

    /// Back past the place at rest by a share of `swing`, and there again.
    private static func spring(_ t: Double, _ swing: Double) -> Double {
        func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t * t * (3 - 2 * t) }
        switch t {
        case ...0: return 1
        case ..<0.51: return mix(1, -swing, t / 0.51)
        case ..<0.79: return mix(-swing, swing * 0.16, (t - 0.51) / 0.28)
        case ..<1: return mix(swing * 0.16, 0, (t - 0.79) / 0.21)
        default: return 0
        }
    }
}
