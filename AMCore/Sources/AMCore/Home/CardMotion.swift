import Foundation

/// The website's card motions (its CardFX module, as the mock's cardfx.js copies it), the pure parts: what each
/// drawing does at a moment in time. The app's views draw them; this is tested against the JavaScript.
/// Built natively so far: card 4 (the machine hand writing) and card 6 (the manor's lamp). The others (cards 2, 3,
/// 5, 7, 8, 9, 10) are not drawn yet (NOTES, sitting 4).
public enum CardMotion {
    /// The website's cubic-bezier, solved for y at x as its script does (24 halvings).
    public static func bezier(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ x: Double) -> Double {
        if x <= 0 { return 0 }
        if x >= 1 { return 1 }
        func cx(_ t: Double) -> Double { 3 * x1 * t * (1 - t) * (1 - t) + 3 * x2 * t * t * (1 - t) + t * t * t }
        func cy(_ t: Double) -> Double { 3 * y1 * t * (1 - t) * (1 - t) + 3 * y2 * t * t * (1 - t) + t * t * t }
        var lo = 0.0, hi = 1.0, t = x
        for _ in 0..<24 {
            let v = cx(t)
            if abs(v - x) < 1e-5 { break }
            if v < x { lo = t } else { hi = t }
            t = (lo + hi) / 2
        }
        return cy(t)
    }
    public static func easeInOut(_ f: Double) -> Double { bezier(0.42, 0, 0.58, 1, f) }

    /// A value over keyframes [(share of the cycle, value)], eased in and out between them.
    public static func pieces(_ k: [(Double, Double)], _ u: Double) -> Double {
        for i in 1..<k.count where u <= k[i].0 {
            let a = k[i - 1], b = k[i]
            let f = b.0 == a.0 ? 1 : (u - a.0) / (b.0 - a.0)
            return a.1 + (b.1 - a.1) * easeInOut(f)
        }
        return k[k.count - 1].1
    }

    // MARK: Card 4: the machine hand slides along the line and its pen bobs.

    public struct HandPose: Equatable, Sendable {
        /// Percent of the layer: the slide (px, py), the bob (bx, by), and the turn about the nib in degrees.
        public var px, py, bx, by, r: Double
    }
    public static let nib = (x: 60.12, y: 67.22)
    static let slideTo = (14.0, -2.06), one = 14.3, hold = 0.03, bob = 3.3
    static let bobX: [(Double, Double)] = [(0, 0), (0.52, 0), (0.57, 0.08), (0.61, 0.1), (0.66, 0), (1, 0)]
    static let bobY: [(Double, Double)] = [(0, 0), (0.07, -0.22), (0.13, 0.06), (0.19, -0.28), (0.25, 0), (0.31, -0.18), (0.37, 0),
                                           (0.52, 0), (0.57, -0.85), (0.61, -0.9), (0.66, -0.08), (0.72, -0.24), (0.78, 0.05),
                                           (0.84, -0.2), (0.9, 0), (1, 0)]
    static let bobR: [(Double, Double)] = [(0, 0), (0.07, -0.12), (0.13, 0.05), (0.19, -0.16), (0.25, 0), (0.31, -0.1), (0.37, 0),
                                           (0.52, 0), (0.57, -0.6), (0.61, -0.65), (0.66, -0.05), (0.72, -0.14), (0.78, 0.04),
                                           (0.84, -0.12), (0.9, 0), (1, 0)]

    /// The hand at `clock` seconds after the card opened (the website's handPose).
    public static func hand(_ clock: Double) -> HandPose {
        let n = floor(clock / one)
        var u = (clock - n * one) / one
        if Int(n) % 2 == 1 { u = 1 - u }
        let f = u <= hold ? 0 : (u >= 1 - hold ? 1 : (u - hold) / (1 - 2 * hold))
        let bu = clock.truncatingRemainder(dividingBy: bob) / bob
        return HandPose(px: slideTo.0 * f, py: slideTo.1 * f, bx: pieces(bobX, bu), by: pieces(bobY, bu), r: pieces(bobR, bu))
    }

    // MARK: Card 6: the lamp in the manor's window breathes.

    /// Where the lamp is, percent of the picture: the pane and the light on the snow under it.
    public static let lamp = (x: 58.56, y: 73.95, castY: 77.55)
    /// The lamp's strength at `clock` seconds: one breath of 4.444 s, lit at the ends, out from 45 to 55 percent,
    /// started 0.6 s in so it is visibly dimming within a second of the tap (the website, 2 December 2026).
    public static func lampLevel(_ clock: Double) -> Double {
        let period = 4.444
        let u = (clock + 0.6).truncatingRemainder(dividingBy: period) / period
        if u < 0.45 { return 1 - easeInOut(u / 0.45) }
        if u < 0.55 { return 0 }
        return easeInOut((u - 0.55) / 0.45)
    }
}

/// Home's opening and closing, from the website's script (mock README round 7): one curve and these times.
public enum HomeMotion {
    public static let curve = (0.4, 0.0, 0.2, 1.0)
    public static let open = 0.7          // the band grows to the card, the picture glides
    public static let sliceFade = 0.3     // the slice fades out
    public static let wordsDelay = 0.25   // the words fade in after
    public static let closeDelay = 0.12   // a close starts a little late
    public static let unroll = 0.85       // first paint: each slice unrolls from the top
    public static let unrollStagger = 0.045
    public static let unrollStart = 0.08
    public static func unrollDelay(index i: Int) -> Double { unrollStart + Double(i) * unrollStagger }
}
