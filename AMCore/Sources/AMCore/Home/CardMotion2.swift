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

// MARK: Card 3: red signals climb the child's roots to the trunk.

extension CardKeys {
    /// Seven routes up the root tree, tip first, percent of the picture (the website's ROOTS).
    public static let roots: [[(Double, Double)]] = [
        [(6.5,59.3),(10.5,60.1),(13.0,59.3),(13.3,59.9),(13.2,62.5),(14.0,63.9),(14.7,63.9),(15.5,65.1),(16.8,65.1),(17.5,63.6),(19.0,63.9),(19.8,65.1),(22.0,64.8),(23.3,63.1),(25.0,58.7),(24.7,50.5),(25.5,49.3)],
        [(8.5,73.0),(10.8,72.1),(13.0,67.2),(15.0,65.4),(16.8,65.1),(17.5,63.6),(19.0,63.9),(19.8,65.1),(22.0,64.8),(22.8,63.9),(25.0,58.7),(24.7,50.5),(25.5,49.3)],
        [(10.0,85.3),(12.3,82.3),(13.3,77.7),(14.3,75.9),(15.5,75.9),(18.7,71.5),(20.7,71.5),(24.0,68.6),(26.2,64.8),(26.5,62.2),(25.5,61.0),(25.0,58.7),(24.7,53.4),(24.7,50.5),(25.5,49.3)],
        [(16.5,87.3),(17.5,86.1),(17.7,83.8),(19.2,79.7),(19.2,75.3),(19.7,73.3),(21.5,70.4),(24.0,68.6),(26.2,64.8),(26.5,62.2),(25.5,61.0),(25.0,58.7),(24.7,53.4),(24.7,50.5),(25.5,49.3)],
        [(48.0,52.3),(47.5,53.1),(44.7,54.0),(44.7,54.9),(43.8,55.8),(41.8,55.8),(41.7,56.4),(40.7,55.8),(39.5,57.8),(34.2,59.9),(33.8,59.3),(32.0,59.6),(30.3,58.1),(28.7,58.1),(27.7,56.4),(27.8,55.5),(27.0,55.8),(26.3,54.6),(26.5,50.8),(25.7,49.6)],
        [(51.0,72.1),(50.0,71.5),(48.0,71.8),(47.2,69.8),(43.7,70.4),(42.0,68.6),(40.8,68.6),(39.2,69.8),(37.8,68.3),(36.0,68.3),(35.3,67.2),(32.3,67.7),(31.8,66.3),(30.7,66.3),(28.8,65.1),(28.3,63.6),(28.0,63.9),(26.8,62.5),(27.2,60.4),(26.3,57.5),(26.3,54.9),(25.8,54.6),(26.3,54.3),(26.5,50.8),(25.7,49.6)],
        [(42.0,88.5),(42.5,87.0),(41.2,84.1),(41.7,80.6),(40.5,78.2),(40.8,75.0),(40.3,74.2),(41.2,73.9),(41.2,72.4),(37.8,68.3),(36.0,68.3),(35.3,67.2),(32.3,67.7),(31.8,66.3),(29.2,65.4),(28.3,63.6),(28.0,63.9),(27.2,63.1),(26.8,62.5),(27.2,60.4),(26.3,57.5),(26.3,54.9),(25.8,54.6),(26.3,54.3),(26.5,50.8),(25.7,49.6)],
    ]
    static let rootOrder = [0, 5, 2, 4, 3, 6, 1]

    /// One soft dot: its centre in points of a `w` x `h` drawing, its radius in points and its strength.
    public struct Dot: Equatable, Sendable { public var x, y, r, a: Double }

    /// The dots of every pulse in flight at `clock` seconds (the website's card3, its timing simulated from
    /// the start: a pulse at once, then one every 2.0, 2.6 or 3.2 s, never more than three at once, each taking
    /// 4 to 6 s by the length of its route). With `reduced`, eight dots rest along the branches at low glow.
    public static func rootDots(_ clock: Double, w: Double, h: Double, reduced: Bool = false) -> [Dot] {
        guard w > 0, h > 0 else { return [] }
        let u = w / 760
        let routes = roots.map { pts -> (pts: [(Double, Double)], cum: [Double]) in
            let p = pts.map { ($0.0 * w / 100, $0.1 * h / 100) }
            var cum = [0.0]
            for j in 1..<p.count { cum.append(cum[j - 1] + hypot(p[j].0 - p[j - 1].0, p[j].1 - p[j - 1].1)) }
            return (p, cum)
        }
        let maxLen = routes.map { $0.cum.last! }.max()!
        func at(_ r: Int, _ s: Double) -> (Double, Double) {
            let rt = routes[r], len = rt.cum.last!
            if s <= 0 { return rt.pts[0] }
            if s >= len { return rt.pts.last! }
            var k = 1
            while k < rt.cum.count - 1 && rt.cum[k] < s { k += 1 }
            let f = (s - rt.cum[k - 1]) / (rt.cum[k] - rt.cum[k - 1])
            return (rt.pts[k - 1].0 + (rt.pts[k].0 - rt.pts[k - 1].0) * f, rt.pts[k - 1].1 + (rt.pts[k].1 - rt.pts[k - 1].1) * f)
        }
        if reduced {
            return [(0, 0.42), (1, 0.5), (2, 0.34), (3, 0.55), (4, 0.3), (4, 0.62), (5, 0.45), (6, 0.58)].map { r, f in
                let p = at(r, routes[r].cum.last! * f)
                return Dot(x: p.0, y: p.1, r: 8 * u, a: 0.4)
            }
        }
        func dur(_ r: Int) -> Double { 4 + 2 * routes[r].cum.last! / maxLen }
        // The launches up to now.
        var flights: [(route: Int, t0: Double)] = []
        var next = 0.0, launched = 0
        while next <= clock {
            let inAir = flights.filter { next < $0.t0 + dur($0.route) }
            if inAir.count >= 3 {
                next = inAir.map { $0.t0 + dur($0.route) }.min()!
                continue
            }
            let r = rootOrder[launched % rootOrder.count]
            flights.append((r, next))
            launched += 1
            next += 2.0 + Double(launched % 3) * 0.6
        }
        func smooth(_ t: Double) -> Double { let t = min(1, max(0, t)); return t * t * (3 - 2 * t) }
        var dots: [Dot] = []
        for f in flights {
            let p = (clock - f.t0) / dur(f.route)
            guard p >= 0, p < 1 else { continue }
            let env = smooth(p / 0.1) * (1 - smooth((p - 0.86) / 0.14))
            let s = p * routes[f.route].cum.last!
            for k in stride(from: 14, through: 1, by: -1) {
                let q = at(f.route, s - Double(k) * 5 * u)
                let a = env * 0.42 * pow(1 - Double(k) / 15, 1.6)
                if a > 0.004 { dots.append(Dot(x: q.0, y: q.1, r: 6 * u * (1 - Double(k) / 22), a: a)) }
            }
            let head = at(f.route, s)
            if env > 0.004 { dots.append(Dot(x: head.0, y: head.1, r: 8 * u, a: env)) }
        }
        return dots
    }
}
