import SwiftUI
import UIKit
import AMCore

/// An icon that makes its motion once each time `plays` goes up, which the tap does as it does its job: the tap waits for
/// nothing. At rest it is the plain InkIcon. With Reduce Motion on it never moves.
struct MovingInk: View {
    var name: String
    var size: CGFloat = 24
    var plays: Int
    /// The icon that stands here at rest, when it is another one.
    var rest: String?
    @State private var run: InkRun?

    init(_ name: String, rest: String? = nil, size: CGFloat = 24, plays: Int) {
        self.name = name; self.rest = rest; self.size = size; self.plays = plays
    }

    var body: some View {
        ZStack {
            if let run, let motion = InkMotion(rawValue: name) {
                TimelineView(.animation) { now in
                    Image(uiImage: InkPlay.picture(motion, at: run.part(now.date), size: size))
                        .renderingMode(.template)
                        .frame(width: size, height: size)
                        .accessibilityHidden(true)
                }
            } else {
                InkIcon(rest ?? name, size: size)
            }
        }
        .transaction { $0.animation = nil }          // the two drawings never fade into each other
        .onChange(of: plays) {
            guard let motion = InkMotion(rawValue: name), !InkPlay.still else { return }
            let now = InkRun(motion.rawValue, motion.milliseconds)
            run = now
            now.atItsEnd { if run === now { run = nil } }
        }
    }
}

/// One motion under way. Its clock starts with its first picture: when the tap keeps the app busy for a moment, as when it
/// opens an article, the motion begins after that and loses nothing.
@MainActor
final class InkRun {
    private let seconds: Double
    private var first: Date?

    init(_ name: String, _ milliseconds: Int) {
        seconds = Double(milliseconds) / 1000
        InkPlay.note(name, milliseconds)
    }

    /// How much of the motion has passed, from 0 to 1.
    func part(_ now: Date) -> Double {
        if first == nil { first = now }
        return now.timeIntervalSince(first ?? now) / seconds
    }

    func atItsEnd(_ done: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [self] in
            let left = first.map { seconds - Date().timeIntervalSince($0) } ?? 0
            if left > 0.005 { DispatchQueue.main.asyncAfter(deadline: .now() + left, execute: done) } else { done() }
        }
    }
}

/// What the moving icons share.
@MainActor
enum InkPlay {
    /// No icon moves: the reader's Reduce Motion.
    static var still: Bool { UIAccessibility.isReduceMotionEnabled || (TestSwitch.still && !stillIsOver) }
    /// UI tests only (`-uiTestingForce STILLENDS`): Reduce Motion went off a second after a finger came down on the logo.
    static var stillIsOver = false

    /// The icon at `t` of its motion, as a template.
    static func picture(_ motion: InkMotion, at t: Double, size: CGFloat) -> UIImage { draw(motion.steps(at: t), of: motion.rawValue, size: size) }

    static func draw(_ steps: [InkStep], of name: String, size: CGFloat) -> UIImage {
        guard let ink = UIImage(named: name) else { return UIImage() }
        drawn += 1
        let whole = CGRect(x: 0, y: 0, width: 128, height: 128)
        return UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { r in
            let g = r.cgContext
            g.scaleBy(x: size / 128, y: size / 128)
            g.interpolationQuality = .high                  // a turned drawing keeps its round edges
            g.setLineCap(.round); g.setLineJoin(.round)
            var strength = 1.0                              // a picture draws at full strength unless it is told
            for step in steps {
                if case .strength(let s) = step { strength = min(1, max(0, s)); g.setAlpha(strength); continue }
                g.saveGState()
                switch step {
                case .picture(let part, let without, let m):
                    g.concatenate(CGAffineTransform(a: m.a, b: m.b, c: m.c, d: m.d, tx: m.tx, ty: m.ty))
                    if let part { g.addPath(path(part.corners, closed: true)); g.clip() }
                    if let without { g.addRect(whole); g.addPath(path(without.corners, closed: true)); g.clip(using: .evenOdd) }
                    ink.draw(in: whole, blendMode: .normal, alpha: strength)
                case .line(let width, let points), .cut(let width, let points):
                    if case .cut = step { g.setBlendMode(.clear) }
                    g.setLineWidth(width); g.addPath(path(points, closed: false)); g.strokePath()
                case .dot(let x, let y, let r):
                    g.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
                case .strength: break
                case .ink(let part):
                    g.addPath(path(part.corners, closed: true)); g.fillPath()
                }
                g.restoreGState()
            }
        }.withRenderingMode(.alwaysTemplate)
    }

    private static func path(_ p: [Double], closed: Bool) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: stride(from: 0, to: p.count - 1, by: 2).map { CGPoint(x: p[$0], y: p[$0 + 1]) })
        if closed { path.closeSubpath() }
        return path
    }

    // UI tests only: which motions began and how many pictures each has drawn (RootView shows it to them).
    static var drawn = 0
    private static var noted: (name: String, at: CFTimeInterval) = ("", 0)
    static func note(_ name: String, _ milliseconds: Int) {
        guard AppModel.uiTesting else { return }
        // A view that SwiftUI holds twice, to measure it, is one icon on the screen.
        let now = CACurrentMediaTime(), again = noted.name == name && now - noted.at < 0.1
        noted = (name, now)
        if again { return }
        let before = drawn
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(milliseconds + 500)) {
            InkRecord.shared.played.append("\(name) \(drawn - before) pictures")
        }
    }
}

@Observable @MainActor
final class InkRecord {
    static let shared = InkRecord()
    var played: [String] = []
}

/// The motion of a tapped tab. The system's tab bar takes finished pictures alone, so a tab's label gets one for each
/// moment, and its own again at the end.
@Observable @MainActor
final class TabInk {
    static let shared = TabInk()
    private(set) var motion: InkMotion?
    private(set) var picture: UIImage?
    @ObservationIgnored private let clock = InkClock()

    func play(_ motion: InkMotion) {
        stop()
        guard !InkPlay.still, Self.iconsShow else { return }
        self.motion = motion
        InkPlay.note(motion.rawValue, motion.milliseconds)
        // The clock starts with its first picture, so a tab that takes a moment to appear loses nothing.
        clock.run(Double(motion.milliseconds) / 1000) { [weak self] t in
            if t >= 1 { self?.stop() } else { self?.picture = InkPlay.picture(motion, at: t, size: AppTabLabel.size) }
        }
    }

    private func stop() {
        clock.stop()
        if motion != nil { motion = nil; picture = nil }
    }

    /// An iPad's floating bar has words alone. Its sidebar has the icons, and so has the bar of a narrow window.
    private static var iconsShow: Bool {
        guard UIDevice.current.userInterfaceIdiom == .pad else { return true }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        func tabs(_ c: UIViewController?) -> UITabBarController? {
            guard let c else { return nil }
            if let found = c as? UITabBarController { return found }
            for child in c.children { if let found = tabs(child) { return found } }
            return nil
        }
        guard let bar = tabs(scenes.first { $0.activationState == .foregroundActive }?.keyWindow?.rootViewController) else { return false }
        return bar.traitCollection.horizontalSizeClass == .compact || !bar.sidebar.isHidden
    }
}

/// The search field's lens. When the last result goes, a red pupil shows in it for a moment and looks left and right.
struct LensIcon: View {
    var size: CGFloat = 20
    var plays: Int
    /// The field has the keyboard: the lens is in ink, else at half its strength.
    var lit = false
    @State private var run: InkRun?

    var body: some View {
        InkIcon("am-search", size: size).foregroundStyle(Theme.ink).opacity(lit ? 1 : 0.5)
            .overlay {
                if let run {
                    TimelineView(.animation) { now in
                        let p = LensGlance.pupil(at: run.part(now.date)), k = size / 128
                        let _ = InkPlay.drawn += 1
                        // The glass is a ring of radius 38 around (53, 54) in the drawing's square.
                        Circle().fill(Theme.red).frame(width: 22.8 * k, height: 22.8 * k)
                            .position(x: (53 + 38 * p.x) * k, y: 54 * k).opacity(p.clear)
                    }
                }
            }
            .accessibilityHidden(true)
            .onChange(of: plays) {
                guard !InkPlay.still else { return }
                let now = InkRun("lens", LensGlance.milliseconds)
                run = now
                now.atItsEnd { if run === now { run = nil } }
            }
    }
}

/// The juggle of the drawn name (LogoJuggle) after a tap on the logo of any bar. The tap goes Home and waits for nothing. Once Home stands, with
/// nothing over it, the name in its bar plays once. This has the one clock, and says at which moment the name is.
@Observable @MainActor
final class LogoTap {
    static let shared = LogoTap()
    /// The juggle's own time in milliseconds, nil at rest.
    private(set) var ms: Double?
    @ObservationIgnored private let clock = InkClock()
    /// A tap that waits for Home, or whose juggle plays: another one changes nothing.
    @ObservationIgnored private var under = false

    private init() {
        NotificationCenter.default.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.rest() }
        }
    }

    func tapped(_ model: AppModel) {
        guard !InkPlay.still, !under else { return }
        under = true
        let covering = Self.over.map(ObjectIdentifier.init), size = Self.window?.bounds.size
        var told = 0.0, passed = 0.0, held = 0.0
        clock.run(3600) { [weak self, weak model] t in
            guard let self, let model else { return }
            let step = t * 3_600_000 - told
            told += step
            let over = Self.over.map(ObjectIdentifier.init), home = model.tab == .home
            // A turn, or a window drawn to another size: the name glides to its new place, and its letters i, which the juggle draws anew at each
            // moment, would stand there before the others.
            if ms != nil, Self.window?.bounds.size != size, !TestSwitch.force("OLDTURN") { return rest() }
            guard ms != nil else {
                // What stood over Home goes first. The reader went elsewhere, or it takes too long: then nothing plays.
                if !home || (over != nil && over != covering) || told > 3000 { rest() }
                else if over == nil, !Opening.shared.plays { ms = 0; InkPlay.note("juggle", Int(LogoJuggle.milliseconds)) }
                return
            }
            // A busy app draws less of it in a second, and skips nothing.
            passed += min(step, 50) / (TestSwitch.force("SLOWJUGGLE") ? 8 : 1)
            if let at = TestSwitch.juggleAt, passed > at, held < 15_000 { held += step; passed = at }
            guard home, over == nil, passed < LogoJuggle.milliseconds else { return rest() }
            if ms != passed { ms = passed; InkPlay.drawn += 1 }
        }
    }

    private func rest() {
        clock.stop()
        under = false
        if ms != nil { ms = nil }
    }

    /// The screen or sheet over the tabs, also while it goes.
    private static var over: UIViewController? { window?.rootViewController?.presentedViewController }
    private static var window: UIWindow? {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        return windows.first { $0.isKeyWindow } ?? windows.first
    }
}

/// The app's drawn name in the bars. After a tap the name in Home's bar juggles the dots of its i's.
struct LogoInk: View {
    /// This is the name in Home's bar, the only one that moves.
    var home = false

    var body: some View {
        let ms = home ? LogoTap.shared.ms : nil
        Self.drawing
            .mask { if ms == nil { Rectangle() } else { Rest().fill(style: FillStyle(eoFill: true)) } }
            .overlay {
                if let ms {
                    ZStack {
                        ForEach(LogoOpening.dots.indices, id: \.self) { i in Stem(i: i).modifier(Lean(i: i, stem: LogoJuggle.stem(i, at: ms))) }
                        Juggled(ms: ms).fill()
                    }
                    .allowsHitTesting(false)
                }
            }
            .transaction { $0.animation = nil }
    }

    /// An i on its foot, as it throws and catches.
    private struct Lean: GeometryEffect {
        var i: Int
        var stem: LogoJuggle.Stem
        func effectValue(size: CGSize) -> ProjectionTransform {
            let k = size.width / 2203, x = LogoOpening.dots[i] * k, foot = LogoOpening.foot * k
            return ProjectionTransform(CGAffineTransform(a: stem.wide, b: 0, c: stem.lean, d: stem.tall,
                                                         tx: x - stem.wide * x - stem.lean * foot, ty: foot - stem.tall * foot))
        }
    }

    /// The three dots in the air. They rise over the name by three quarters of its height, which the bar of 48 points has room for at the
    /// usual text size. A larger name has less room over it, and its throws are as much lower, so no dot comes under the clock.
    private struct Juggled: Shape {
        var ms: Double
        func path(in r: CGRect) -> Path {
            let k = r.width / 2203, room = max(0, (48 - r.height) / 2 - 1) / k
            return Path { p in
                for d in LogoJuggle.dots(at: ms, lift: min(1, (room + 17) / 229)) {
                    LogoInk.dot(in: &p, wide: d.wide, tall: d.tall) { CGPoint(x: r.minX + (d.x + $0) * k, y: r.minY + (d.y + $1) * k) }
                }
            }
        }
    }

    private static var drawing: some View { Image(decorative: "am-logo").renderingMode(.template).resizable().aspectRatio(contentMode: .fit) }

    /// The name without the three i's that have a dot of their own. The app's opening draws the dots itself, and the i's one by one, as the
    /// juggle does.
    struct Letters: View {
        var body: some View { LogoInk.drawing.mask { Rest().fill(style: FillStyle(eoFill: true)) } }
    }

    /// One of those i's, without its dot, in its place in the name: the same drawing, so at rest nothing shows that it stands alone.
    struct Stem: View {
        var i: Int
        var body: some View { LogoInk.drawing.mask { Room(x: LogoOpening.letters[i]) } }

        private struct Room: Shape {
            var x: Double
            func path(in r: CGRect) -> Path { Path(LogoInk.stem(x, in: r)) }
        }
    }

    /// The room of an i under its dot, for the letter that begins at `x`: from white to white on all sides.
    nonisolated private static func stem(_ x: Double, in r: CGRect) -> CGRect {
        let k = r.width / 2203
        return CGRect(x: r.minX + (x - 5) * k, y: r.minY + 84 * k, width: 85 * k, height: 186 * k)
    }

    /// One dot as the drawing has it, 23 to each side of its middle. `at`: where a place beside the middle stands.
    nonisolated static func dot(in p: inout Path, wide: Double = 1, tall: Double = 1, at: (Double, Double) -> CGPoint) {
        let x = 23 * wide, y = 30 * tall
        p.move(to: at(-x, 0))
        p.addCurve(to: at(x, 0), control1: at(-x, -y), control2: at(x, -y))
        p.addCurve(to: at(-x, 0), control1: at(x, y), control2: at(-x, y))
    }

    /// Everything but those i's and their dots. The cut round a dot leaves about a pixel or more of paper on each side, so that no edge of it shows,
    /// also when the name is pressed (InkStamp). The nearest letter is 55 from a dot's middle, and the i itself begins at 99.
    private struct Rest: Shape {
        func path(in r: CGRect) -> Path {
            let k = r.width / 2203
            return Path { p in
                p.addRect(r)
                for x in LogoOpening.letters {
                    p.addRect(CGRect(x: r.minX + (x + 2) * k, y: r.minY + 17 * k, width: 72 * k, height: 67 * k))
                    p.addRect(LogoInk.stem(x, in: r))
                }
            }
        }
    }
}

/// Moves something from 0 to 1 in so many seconds, and says so at each picture of the screen.
@MainActor
final class InkClock {
    private var clock: CADisplayLink?
    private var began: CFTimeInterval = 0

    func run(_ seconds: Double, _ each: @escaping (Double) -> Void) {
        clock?.invalidate()
        began = 0
        let clock = CADisplayLink(target: Beat { [weak self] c in
            guard let self else { return c.invalidate() }
            if began == 0 { began = c.timestamp }
            let t = min(1, (c.targetTimestamp - began) / seconds)
            if t >= 1 { stop() }
            each(t)
        }, selector: #selector(Beat.tick(_:)))
        clock.add(to: .main, forMode: .common)
        self.clock = clock
    }

    func stop() {
        clock?.invalidate()
        clock = nil
    }

    private final class Beat: NSObject {
        let each: (CADisplayLink) -> Void
        init(_ each: @escaping (CADisplayLink) -> Void) { self.each = each }
        @objc func tick(_ clock: CADisplayLink) { each(clock) }
    }
}

/// The open article's card in the Menu has its corner folded over, as on the website (`.amv-pic::after`): 15 points at the
/// picture's top right, paper outside the fold and red inside it. It folds in 0.21 seconds, once the Menu has come up.
struct FoldedCorner: View {
    @State private var folded = InkPlay.still

    var body: some View {
        ZStack {
            Rectangle().fill(Color.white)
            Path { $0.addLines([CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 15), CGPoint(x: 15, y: 15)]) }.fill(Theme.red)
        }
        .frame(width: 15, height: 15)
        .scaleEffect(folded ? 1 : 0.001, anchor: .topTrailing)
        .allowsHitTesting(false).accessibilityHidden(true)
        .onAppear { if !folded { withAnimation(.easeOut(duration: 0.21).delay(0.25)) { folded = true } } }
    }
}
