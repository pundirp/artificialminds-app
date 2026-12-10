import Foundation

/// Keyframed values of the website's CSS animations, for the card motions the app draws natively.
/// A CSS keyframe list with `animation-timing-function: ease-in-out` is `CardMotion.pieces` over one cycle.
public enum CardKeys {
    /// Where in its cycle an animation is at `clock` seconds, given its period and its (negative) CSS delay.
    public static func phase(_ clock: Double, period: Double, delay: Double) -> Double {
        let t = clock - delay
        let r = t.truncatingRemainder(dividingBy: period)
        return (r < 0 ? r + period : r) / period
    }

    // MARK: Card 2: the phone on the empty seat lights, a typing bubble rises over it, its dots wave.

    /// The screen's centre and size, the halo's width, the bubble's width and the tip of its tail: percent of
    /// the picture (the website's PHONE).
    public static let phone = (x: 49.48, y: 60.53, w: 4.571, h: 1.357, halo: 17.0, bubble: 4.86, tip: 58.97)
    static let screenKeys: [(Double, Double)] = [(0, 0), (0.2, 0.95), (0.65, 0.95), (0.85, 0), (1, 0)]
    static let haloKeys: [(Double, Double)] = [(0, 0), (0.03, 0), (0.24, 0.8), (0.68, 0.8), (0.88, 0), (1, 0)]
    static let bubbleKeys: [(Double, Double)] = [(0, 0), (0.17, 0), (0.32, 1), (0.52, 1), (0.67, 0), (1, 0)]
    static let bubbleRise: [(Double, Double)] = [(0, 2), (0.17, 2), (0.32, 0), (1, 0)]
    static let dotKeys: [(Double, Double)] = [(0, 0.45), (0.5, 1), (1, 0.45)]
    static let dotRise: [(Double, Double)] = [(0, 0), (0.5, -3.4), (1, 0)]

    public struct Phone: Equatable, Sendable {
        public var screen: Double, halo: Double, bubble: Double
        /// Points the bubble sits below its place as it fades in.
        public var bubbleDrop: Double
        /// Each dot's opacity and lift in points.
        public var dots: [(opacity: Double, lift: Double)]
        public static func == (a: Phone, b: Phone) -> Bool {
            a.screen == b.screen && a.halo == b.halo && a.bubble == b.bubble && a.bubbleDrop == b.bubbleDrop
                && a.dots.map(\.opacity) == b.dots.map(\.opacity) && a.dots.map(\.lift) == b.dots.map(\.lift)
        }
    }

    /// The phone at `clock` seconds after the card opened; `reduced` holds it still as the website does
    /// (screen 0.8, halo 0.55, bubble shown, dots 0.7).
    public static func phone(_ clock: Double, reduced: Bool = false) -> Phone {
        if reduced { return Phone(screen: 0.8, halo: 0.55, bubble: 1, bubbleDrop: 0, dots: Array(repeating: (0.7, 0), count: 3)) }
        let u = phase(clock, period: 6.667, delay: -1)
        let dots = (0..<3).map { k -> (opacity: Double, lift: Double) in
            let d = -((1.6 - 0.2667 * Double(k)).truncatingRemainder(dividingBy: 1.6))
            let v = phase(clock, period: 1.6, delay: d)
            return (CardMotion.pieces(dotKeys, v), CardMotion.pieces(dotRise, v))
        }
        return Phone(screen: CardMotion.pieces(screenKeys, u), halo: CardMotion.pieces(haloKeys, u),
                     bubble: CardMotion.pieces(bubbleKeys, u), bubbleDrop: CardMotion.pieces(bubbleRise, u), dots: dots)
    }
}
