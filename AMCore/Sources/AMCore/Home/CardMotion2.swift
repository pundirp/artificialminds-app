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
        let durs = routes.indices.map { 4 + 2 * routes[$0].cum.last! / maxLen }
        func dur(_ r: Int) -> Double { durs[r] }
        // The launches up to now, carried on from the last frame's when it can be (see `RootRun`), or from a fresh
        // run when the clock jumped far ahead (see `CardKeys.restart`).
        guard clock.isFinite else { return [] }
        var run = rootCheckpoint.load { $0.durs == durs && $0.clock <= clock - $0.origin } ?? RootRun(durs: durs)
        if let origin = restart(clock, from: run.origin, next: run.next) { run = RootRun(durs: durs); run.origin = origin }
        let local = clock - run.origin
        while run.next <= local {
            let next = run.next
            // A flight landed by now has landed for every later launch and every later clock, so it is dropped
            // (only when the drawing below would also read it as landed, so no value changes).
            run.flights.removeAll { !(next < $0.t0 + dur($0.route)) && (next - $0.t0) / dur($0.route) >= 1 }
            let inAir = run.flights.filter { next < $0.t0 + dur($0.route) }
            if inAir.count >= 3 {
                run.next = inAir.map { $0.t0 + dur($0.route) }.min()!
                continue
            }
            let r = rootOrder[run.launched % rootOrder.count]
            run.flights.append((r, next))
            run.launched += 1
            run.next += 2.0 + Double(run.launched % 3) * 0.6
        }
        run.clock = local
        rootCheckpoint.save(run)
        let flights = run.flights
        func smooth(_ t: Double) -> Double { let t = min(1, max(0, t)); return t * t * (3 - 2 * t) }
        var dots: [Dot] = []
        for f in flights {
            let p = (local - f.t0) / dur(f.route)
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

// MARK: Card 5: the lattice's paper cards flash red, one after another, about five at once.

extension CardKeys {
    /// The outline of each paper card on the lattice, x then y, fractions of the picture (the website's CARDS).
    public static let latticeCards: [[Double]] = [
        [0.5877, 0.0741, 0.6804, 0.0759, 0.6908, 0.1249, 0.5888, 0.1227],
        [0.2224, 0.074, 0.3144, 0.0763, 0.3072, 0.1267, 0.1936, 0.1312],
        [0.7207, 0.1153, 0.8344, 0.1159, 0.8543, 0.1693, 0.7319, 0.1713],
        [0.4547, 0.1206, 0.5571, 0.1207, 0.5623, 0.1758, 0.4496, 0.1742],
        [0.2063, 0.1376, 0.3073, 0.139, 0.2883, 0.1909, 0.1833, 0.188],
        [0.1409, 0.1868, 0.1828, 0.1879, 0.1826, 0.1884, 0.246, 0.1902, 0.2249, 0.241, 0.1156, 0.2381],
        [0.281, 0.218, 0.3894, 0.2248, 0.3652, 0.2966, 0.2533, 0.2783],
        [0.6401, 0.2306, 0.7409, 0.2302, 0.749, 0.2749, 0.7669, 0.3147, 0.6478, 0.3173],
        [0.209, 0.2871, 0.3122, 0.2892, 0.295, 0.3383, 0.1879, 0.3382],
        [0.4639, 0.3167, 0.5712, 0.3168, 0.5742, 0.3766, 0.4544, 0.3768],
        [0.139, 0.3382, 0.2473, 0.3383, 0.2257, 0.3918, 0.1141, 0.3898],
        [0.6727, 0.3458, 0.788, 0.3457, 0.8124, 0.4051, 0.694, 0.4053],
        [0.2702, 0.3626, 0.3756, 0.3671, 0.3586, 0.4274, 0.2433, 0.4208],
        [0.2103, 0.4277, 0.316, 0.4283, 0.2991, 0.4852, 0.1873, 0.4814],
        [0.6414, 0.4249, 0.7348, 0.422, 0.756, 0.4857, 0.6521, 0.4872],
        [0.1462, 0.4821, 0.2627, 0.486, 0.2438, 0.5426, 0.1207, 0.5391],
        [0.6819, 0.5, 0.7998, 0.497, 0.8199, 0.5582, 0.695, 0.5598],
        [0.2798, 0.5286, 0.3888, 0.5312, 0.3622, 0.6006, 0.2541, 0.5898],
        [0.6054, 0.5718, 0.7294, 0.5688, 0.7467, 0.6312, 0.6461, 0.6332, 0.6491, 0.622, 0.643, 0.6099, 0.6343, 0.6058, 0.6214, 0.6086, 0.6166, 0.6134, 0.6126, 0.6239],
        [0.2144, 0.5821, 0.2563, 0.5831, 0.2533, 0.5902, 0.3141, 0.5962, 0.3019, 0.638, 0.1931, 0.6348],
        [0.462, 0.6258, 0.5682, 0.626, 0.5693, 0.6886, 0.453, 0.6884],
        [0.1476, 0.6348, 0.261, 0.6397, 0.2418, 0.6956, 0.1257, 0.6898],
        [0.6806, 0.6452, 0.7926, 0.6426, 0.8098, 0.7031, 0.6894, 0.7029],
        [0.2831, 0.6782, 0.3929, 0.6779, 0.3621, 0.7536, 0.2561, 0.7363],
        [0.2018, 0.6963, 0.2722, 0.7004, 0.2553, 0.7367, 0.2782, 0.7404, 0.2704, 0.7522, 0.1786, 0.752],
        [0.132, 0.7524, 0.2468, 0.7558, 0.2277, 0.8086, 0.1117, 0.8063],
        [0.4621, 0.7699, 0.5693, 0.7702, 0.5704, 0.8333, 0.4557, 0.8333],
        [0.6983, 0.7673, 0.8042, 0.7652, 0.8188, 0.8144, 0.8233, 0.8187, 0.838, 0.8401, 0.7423, 0.8779, 0.7214, 0.8346, 0.7151, 0.8362],
        [0.2111, 0.8088, 0.228, 0.8091, 0.2282, 0.8086, 0.3256, 0.8104, 0.3123, 0.8541, 0.2919, 0.8781, 0.1897, 0.852],
        [0.3469, 0.8744, 0.4514, 0.8744, 0.4491, 0.9336, 0.336, 0.934],
        [0.5856, 0.8744, 0.6794, 0.8744, 0.6862, 0.9329, 0.583, 0.933]
    ]

    /// A small seeded generator, so the flashes are the same every time the card opens (the website uses
    /// Math.random; the rhythm, not the order, is what the reader sees).
    struct Seeded: Sendable {
        var s: UInt64
        mutating func next() -> Double {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return Double(s >> 11) / Double(1 << 53)
        }
        mutating func between(_ a: Double, _ b: Double) -> Double { a + next() * (b - a) }
    }

    /// How red each card is (0 to 0.8) at `clock` seconds: a new card every 0.2 to 0.55 s, each lit for 2.2 to
    /// 3.4 s (up over 30 percent, held to 55, then down), chosen as the farthest from the lit ones of six picked,
    /// five already part-lit at the start. With `reduced`, none (the website draws nothing then).
    public static func latticeLevels(_ clock: Double, reduced: Bool = false) -> [Double] {
        var out = Array(repeating: 0.0, count: latticeCards.count)
        if reduced { return out }
        func ease(_ f: Double) -> Double { f < 0.5 ? 2 * f * f : 1 - pow(-2 * f + 2, 2) / 2 }
        func level(_ u: Double) -> Double {
            if u < 0.3 { return ease(u / 0.3) }
            if u < 0.55 { return 1 }
            return 1 - ease((u - 0.55) / 0.45)
        }
        // The flashes up to now, carried on from the last frame's when it can be (see `LatticeRun`), or from a fresh
        // run when the clock jumped far ahead (see `CardKeys.restart`).
        guard clock.isFinite else { return out }
        var run = latticeCheckpoint.load { $0.clock <= clock - $0.origin } ?? LatticeRun.start()
        if let origin = restart(clock, from: run.origin, next: run.next) { run = LatticeRun.start(); run.origin = origin }
        let local = clock - run.origin
        while run.next <= local {
            let t = run.next
            let k = run.pick(at: t)
            if k >= 0 { let dur = run.rng.between(2.2, 3.4); run.lit.append((k, t, dur)) }
            run.next += run.rng.between(0.2, 0.55)
        }
        run.clock = local
        latticeCheckpoint.save(run)
        for l in run.lit {
            let u = (local - l.t0) / l.dur
            if u >= 0 && u < 1 { out[l.k] = max(out[l.k], 0.8 * level(u)) }
        }
        return out
    }

    static let latticeCentres: [(Double, Double)] = latticeCards.map { p in
        let xs = stride(from: 0, to: p.count, by: 2).map { p[$0] }, ys = stride(from: 1, to: p.count, by: 2).map { p[$0] }
        return ((xs.min()! + xs.max()!) / 2, (ys.min()! + ys.max()!) / 2)
    }

    /// The lattice's simulation, stepped flash by flash from the card's opening. Each frame used to replay every
    /// flash since then, so a frame grew slower the longer the card stayed open; now finished flashes are
    /// dropped and each frame carries on from the last one's run (`latticeCheckpoint`), so a frame costs the
    /// same at any time. Every value is the same as the full replay's, until the clock jumps far ahead (`restart`).
    struct LatticeRun: Sendable {
        var rng = Seeded(s: 20261202)
        var lit: [(k: Int, t0: Double, dur: Double)] = []
        var next = 0.0
        /// The clock this run was stepped to: it is good for that clock and every later one.
        var clock = -Double.infinity
        /// The card's clock at this run's own 0 (its times are counted from there): 0, or where a restart began.
        var origin = 0.0

        static func start() -> LatticeRun {
            var run = LatticeRun()
            for _ in 0..<5 {
                let k = run.pick(at: 0)
                if k >= 0 {
                    let dur = run.rng.between(2.2, 3.4)
                    let t0 = -run.rng.next() * 0.8 * dur
                    run.lit.append((k, t0, dur))
                }
            }
            return run
        }

        /// The next card to light at `t`: of six picked, the farthest from the lit ones.
        mutating func pick(at t: Double) -> Int {
            // Steps come in time order, so a flash over by `t` is over for every later step and clock: drop it,
            // but only when the final level test (`u < 1`) also reads it as over, so no value changes.
            lit.removeAll { !(t < $0.t0 + $0.dur) && (t - $0.t0) / $0.dur >= 1 }
            let n = CardKeys.latticeCards.count, centres = CardKeys.latticeCentres
            var best = -1, bestD = -1.0
            for _ in 0..<6 {
                let k = min(n - 1, Int(rng.next() * Double(n)))
                if lit.contains(where: { $0.k == k && t < $0.t0 + $0.dur }) { continue }
                var d = Double.infinity
                for l in lit where t < l.t0 + l.dur {
                    d = min(d, pow(centres[l.k].0 - centres[k].0, 2) + pow(centres[l.k].1 - centres[k].1, 2))
                }
                if d > bestD { best = k; bestD = d }
            }
            return best
        }
    }
    static let latticeCheckpoint = Checkpoint<LatticeRun>()
}

/// Card 3's launches, stepped from the card's opening (as `LatticeRun`): landed flights are dropped and each
/// frame carries on from the last one's run, so a frame costs the same however long the card has been open.
struct RootRun: Sendable {
    /// Each route's flight time, which depends on the drawing's shape: a run is only carried on at the same.
    var durs: [Double]
    var flights: [(route: Int, t0: Double)] = []
    var next = 0.0, launched = 0
    var clock = -Double.infinity
    var origin = 0.0
}

extension CardKeys {
    static let rootCheckpoint = Checkpoint<RootRun>()

    /// The most simulated time one frame replays (`maxReplay`), and the steps a restart lines up on (`restartStep`).
    static let maxReplay = 120.0, restartStep = 30.0

    /// Where a fresh run should start, when stepping a run (counted from `origin`, its next step at `next`) on to
    /// `clock` would replay more than `maxReplay` seconds: the clock jumped (the app came back after hours with a
    /// card still open, the wall clock changed). The fresh run starts on a whole `restartStep` of the clock, so
    /// frames after a jump are the same whichever caller drew first, and one frame replays under 30 s. Frames that
    /// step on in time are never restarted, so they equal the full replay from the card's opening, as before; a card
    /// plays for 30 s, well inside `maxReplay`. nil: carry the run on.
    static func restart(_ clock: Double, from origin: Double, next: Double) -> Double? {
        guard clock - origin - next > maxReplay else { return nil }
        return clock - clock.truncatingRemainder(dividingBy: restartStep)
    }
}

/// One saved simulation state, shared by every caller (the card draws on the main thread, the tests anywhere).
final class Checkpoint<State: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var state: State?

    func load(where usable: (State) -> Bool) -> State? {
        lock.lock(); defer { lock.unlock() }
        guard let s = state, usable(s) else { return nil }
        return s
    }

    func save(_ s: State) {
        lock.lock(); defer { lock.unlock() }
        state = s
    }
}

// MARK: Card 7: the reader's crossed foot swings about the ankle; the lamp's shade glows pink and back.

extension CardKeys {
    /// The card's crop of the 1774 x 887 original (left, top, width, height); positions below are original pixels.
    static let readerCrop = (x: 376.0, y: 260.1, w: 994.0, h: 626.9)
    /// The ankle, as a fraction of the card's picture.
    public static let readerPivot = ((755 - readerCrop.x) / readerCrop.w, (725 - readerCrop.y) / readerCrop.h)
    /// The pink box under the lamp's cover, as fractions of the card's picture: x, y, w, h.
    public static let readerLamp = ((920 - readerCrop.x) / readerCrop.w, (394 - readerCrop.y) / readerCrop.h,
                                    104 / readerCrop.w, 36 / readerCrop.h)
    static let footKeys: [(Double, Double)] = [(0, 2.4), (0.12, 2.4), (0.56, -3.0), (1, 2.4)]

    /// The foot's turn in degrees at `clock` seconds after the card opened (the website's readerAngle, whose
    /// clock starts at 0.85 s so the swing passes through the drawn pose first). 0 with Reduce Motion.
    public static func footAngle(_ clock: Double, reduced: Bool = false) -> Double {
        if reduced { return 0 }
        let t = clock + 0.85
        let u = t.truncatingRemainder(dividingBy: 2.6) / 2.6
        let g = min(1, t / 1.2)
        return g * g * (3 - 2 * g) * CardMotion.pieces(footKeys, u)
    }

    /// The pink glow under the lamp's cover: up over 2 s and back over 2 s, ease in and out. Lit with Reduce Motion.
    public static func readerLampLevel(_ clock: Double, reduced: Bool = false) -> Double {
        if reduced { return 1 }
        let u = clock.truncatingRemainder(dividingBy: 4) / 2
        return CardMotion.easeInOut(u <= 1 ? u : 2 - u)
    }
}

// MARK: Card 10: the greeting. The spectacles nod, the cap tips, a light crosses both lenses and the viewfinder.

extension CardKeys {
    /// The card's crop of the 1536 x 1024 hero: left, top, width, height. Positions below are hero pixels.
    static let lensCrop = (x: 107.0, y: 144.0, w: 1348.0, h: 774.0)
    static func lensFrac(_ x: Double, _ y: Double) -> (Double, Double) { ((x - lensCrop.x) / lensCrop.w, (y - lensCrop.y) / lensCrop.h) }
    public static let capPivot = lensFrac(1402, 604)
    public static let specPivot = lensFrac(178, 610)
    /// Each lens's glass as a fraction of the picture: centre x, centre y, width, height, turn in degrees.
    public static let lensGlass: [(Double, Double, Double, Double, Double)] = [(457.6, 669.8, 156, 138, -74), (1087.6, 670.5, 135, 152, -6.4)].map {
        let c = lensFrac($0.0, $0.1); return (c.0, c.1, 2 * $0.2 / lensCrop.w, 2 * $0.3 / lensCrop.h, $0.4)
    }
    /// The viewfinder's glass: left, top, width, height as fractions, and its corner radius in hero pixels.
    public static let viewfinder = (lensFrac(941, 266).0, lensFrac(941, 266).1, 94 / lensCrop.w, 58 / lensCrop.h, 6.0)
    public static let lensSlant = 40.0

    public struct Greeting: Equatable, Sendable {
        /// Whether the moving layer shows at all, and its opacity (it fades in and out while the moves are tiny).
        public var visible: Bool
        public var layer: Double
        /// Degrees: the cap turns anticlockwise (its brim dips), the spectacles clockwise. Positive is clockwise.
        public var cap: Double
        public var spec: Double
        public var specPatch: Double
        /// The light on the lenses and on the viewfinder (opacity), and where its band is, percent of the glass.
        public var glass: Double
        public var bandX: Double
        public var viewfinder: Double
        public var viewfinderBandX: Double
        public static let rest = Greeting(visible: false, layer: 0, cap: 0, spec: 0, specPatch: 0, glass: 0, bandX: -140,
                                          viewfinder: 0, viewfinderBandX: -280)
    }

    static func lensSmooth(_ x: Double) -> Double { x * x * x * (x * (x * 6 - 15) + 10) }
    static func lensBump(_ u: Double) -> Double {
        if u <= 0 || u >= 1 { return 0 }
        return u < 0.42 ? lensSmooth(u / 0.42) : lensSmooth((1 - u) / 0.58)
    }
    static func lensFade(_ u: Double) -> Double {
        if u <= 0 || u >= 1 { return 0 }
        return u < 0.25 ? lensSmooth(u / 0.25) : u > 0.75 ? lensSmooth((1 - u) / 0.25) : 1
    }

    /// The greeting at `clock` seconds after the card opened (the website's card10 pose: the first greeting 0.3 s
    /// in, then one every cycle, 3 s of rest between). Nothing with Reduce Motion.
    public static func greeting(_ clock: Double, reduced: Bool = false) -> Greeting {
        if reduced { return .rest }
        let d = 2.3, specD = d * 0.86
        let capAt = 0.95, specAt = 0.0
        let total = max(capAt + d, specAt + specD), cycle = total + 3
        let edge = 0.06 * min(d, specD)
        var t = clock - 0.3
        if t < 0 { return .rest }
        t = t.truncatingRemainder(dividingBy: cycle)
        guard t > 0 && t < total else { return .rest }
        let uc = (t - capAt) / d, us = (t - specAt) / specD
        let clamped = min(1, max(0, uc))
        return Greeting(visible: true, layer: min(1, t / edge, (total - t) / edge),
                        cap: -2 * lensBump(uc), spec: 2 * lensBump(us), specPatch: min(1, 4 * lensBump(us)),
                        glass: 0.35 * lensFade(uc), bandX: -140 + 280 * clamped,
                        viewfinder: 0.25 * lensFade(uc), viewfinderBandX: -280 + 560 * clamped)
    }
}

// MARK: Card 9: the robot arm shudders every few seconds and the cuff swings.

extension CardKeys {
    /// The drawing's own units (the maths is done at 1290 x 1200), the arm's joint and the cuff's pinch point.
    public static let armSize = (w: 1290.0, h: 1200.0)
    public static let armJoint = (1141.12, 739.93)
    public static let cuffPinch = (183.24, 523.02)

    /// The arm's and the cuff's turn in degrees, `t` seconds into one shake (the website's angles).
    public static func shakeAngles(_ t: Double) -> (theta: Double, phi: Double) {
        let th = 0.3 * exp(-t / 0.3) * sin(2 * .pi * 10 * t)
        var ph = 0.0
        if t > 0.08 { ph = 2 * exp(-(t - 0.08) / 0.9) * sin(2 * .pi * 2.2 * (t - 0.08)) }
        return (th, ph)
    }

    /// The website's test for the end of a shake: both swings under 0.05 degrees.
    static func shakeFinished(_ t: Double) -> Bool {
        t > 0.08 && 0.3 * exp(-t / 0.3) < 0.05 && 2 * exp(-max(0, t - 0.08) / 0.9) < 0.05
    }

    /// How long one shake lasts, found as the website's frame loop finds it.
    public static let shakeLength: Double = {
        var t = 0.0
        while !shakeFinished(t) { t += 1.0 / 240 }
        return t
    }()

    /// The turns at `clock` seconds after the card opened: the first shake 0.5 s in, then one a second after each
    /// ends. Still with Reduce Motion.
    public static func armShake(_ clock: Double, reduced: Bool = false) -> (theta: Double, phi: Double) {
        let t = clock - 0.5
        if reduced || t < 0 { return (0, 0) }
        let u = t.truncatingRemainder(dividingBy: shakeLength + 1.0)
        return u < shakeLength ? shakeAngles(u) : (0, 0)
    }
}

// MARK: Card 8: the gust. The van sways, the awning ripples, the baker breathes, her apron lifts, her head tilts.

/// The essay's wind signals with its fixed settings (the website's card8, 4 December 2026), stepped as the
/// website steps them (240 steps a second), started 20 seconds into their own run and eased in over 0.5 s.
public struct Gust: Sendable {
    public static let size = (w: 1371.0, h: 1021.0)
    public static let pivot = (430.0, 932.0)
    public static let neck = (1120.0, 392.0)
    static let lead = 0.3, step = 1.0 / 240
    static let cfg = (A: 0.75, W: 8.0, B: 1.9, P: 8.0, T: 0.5)

    struct Osc: Sendable { var w, z: Double; var x = 0.0, v = 0.0; var seed, lead, norm: Double }

    /// What the shader needs: the van's turn and the head's tilt in degrees; the awning's lift (a, b) and wave
    /// phase; the breath and the apron in drawing units.
    public struct State: Equatable, Sendable { public var th = 0.0, awA = 0.0, awB = 0.0, phase = 0.0, br = 0.0, ap = 0.0, tilt = 0.0 }

    // 6.2832, not 2 pi: the website's own rounded constant, kept so the signals equal the website's.
    var van = Osc(w: 6.2832 * 0.85, z: 0.10, seed: 3, lead: 0, norm: 17.121128100147665)
    var awn = Osc(w: 6.2832 * 2.3, z: 0.18, seed: 19, lead: 0.3, norm: 208.85069274284268)
    var apr = Osc(w: 6.2832 * 1.4, z: 0.25, seed: 31, lead: 0.15, norm: 84.05243158197392)
    var tau = 20.0, bt = 0.0, age = 0.0
    public private(set) var state = State()

    public init() {
        for i in 0..<(240 * 20) {
            let t = Double(i) * Gust.step
            Gust.stepOsc(&van, t, Gust.step); Gust.stepOsc(&awn, t, Gust.step); Gust.stepOsc(&apr, t, Gust.step)
        }
        update()
    }

    static func hash(_ i: Double) -> Double { let x = sin(i * 127.1 + 311.7) * 43758.5453; return (x - floor(x)) * 2 - 1 }
    static func noise(_ x: Double) -> Double {
        let i = floor(x), f = x - i, u = f * f * f * (f * (f * 6 - 15) + 10)
        return hash(i) * (1 - u) + hash(i + 1) * u
    }
    static func envelope(_ t: Double) -> Double {
        let e = 0.5 + 0.22 * sin(6.2832 * t / 9.1 + 0.7) + 0.17 * sin(6.2832 * t / 5.3 + 2.1)
            + 0.12 * sin(6.2832 * t / 3.1 + 4.0) + 0.25 * noise(t * 0.22 + 11)
        let k = min(1, max(0, (e + 0.1) / 1.3))
        return 0.12 + 0.88 * pow(k, 1.5)
    }
    static func turbulence(_ t: Double, _ seed: Double) -> Double {
        0.6 * noise(t * 1.1 + seed) + 0.5 * noise(t * 2.3 + seed + 7) + 0.3 * sin(6.2832 * 0.83 * t + seed + 0.5 * noise(t * 0.4 + seed))
    }
    static func push(_ t: Double, _ seed: Double) -> Double {
        let e = envelope(t), de = (envelope(t + 0.02) - envelope(t - 0.02)) / 0.04
        return e * turbulence(t, seed) + 1.2 * de
    }
    static func stepOsc(_ o: inout Osc, _ t: Double, _ h: Double) {
        let a = push(t + o.lead, o.seed) - o.w * o.w * o.x - 2 * o.z * o.w * o.v
        o.v += a * h; o.x += o.v * h
    }

    mutating func update() {
        var r = min(1, age / 0.5); r = r * r * (3 - 2 * r)
        let c = Gust.cfg
        state.th = r * c.A * van.x * van.norm
        let ev = Gust.envelope(tau + Gust.lead)
        state.awA = r * c.W * (0.6 * awn.x * awn.norm + 0.5 * (ev - 0.4))
        state.awB = r * c.W * 0.25 * ev
        state.phase = 6.2832 * 1.6 * tau
        state.ap = r * c.P * (0.7 * apr.x * apr.norm + 0.5 * (Gust.envelope(tau + apr.lead) - 0.4))
        let f = 6.2832 * bt / 4.6 + 0.4 * sin(6.2832 * bt / 17)
        state.br = r * c.B * (sin(f) + 0.2 * sin(2 * f + 0.6)) / 1.2
        state.tilt = r * c.T * sin(6.2832 * bt / 21 + 1) * (0.75 + 0.25 * sin(6.2832 * bt / 8.3))
    }

    /// Moves the wind on by `dt` seconds (a frame's time).
    public mutating func advance(_ dt: Double) {
        let n = max(1, Int(ceil(dt / Gust.step))), h = dt / Double(n)
        for _ in 0..<n {
            Gust.stepOsc(&van, tau, h); Gust.stepOsc(&awn, tau, h); Gust.stepOsc(&apr, tau, h); tau += h
        }
        bt += min(dt, 0.1)
        age += min(dt, 0.1)
        update()
    }
}
