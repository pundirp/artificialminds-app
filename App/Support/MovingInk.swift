import SwiftUI
import UIKit
import AMCore

/// An icon that makes its motion once each time `plays` goes up, which the tap does as it does its job: the tap waits for
/// nothing. At rest it is the plain InkIcon. With Reduce Motion on it never moves.
struct MovingInk: View {
    var name: String
    var size: CGFloat = 24
    var plays: Int
    @State private var run: InkRun?

    init(_ name: String, size: CGFloat = 24, plays: Int) { self.name = name; self.size = size; self.plays = plays }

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
                InkIcon(name, size: size)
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
    static var still: Bool { UIAccessibility.isReduceMotionEnabled || TestSwitch.still }

    /// The icon at `t` of its motion, as a template.
    static func picture(_ motion: InkMotion, at t: Double, size: CGFloat) -> UIImage {
        guard let ink = UIImage(named: motion.rawValue) else { return UIImage() }
        drawn += 1
        let whole = CGRect(x: 0, y: 0, width: 128, height: 128)
        return UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { r in
            let g = r.cgContext
            g.scaleBy(x: size / 128, y: size / 128)
            g.setLineCap(.round); g.setLineJoin(.round)
            for step in motion.steps(at: t) {
                g.saveGState()
                switch step {
                case .picture(let part, let without, let m):
                    g.concatenate(CGAffineTransform(a: m.a, b: m.b, c: m.c, d: m.d, tx: m.tx, ty: m.ty))
                    if let part { g.addPath(path(part.corners, closed: true)); g.clip() }
                    if let without { g.addRect(whole); g.addPath(path(without.corners, closed: true)); g.clip(using: .evenOdd) }
                    ink.draw(in: whole)
                case .line(let width, let points), .cut(let width, let points):
                    if case .cut = step { g.setBlendMode(.clear) }
                    g.setLineWidth(width); g.addPath(path(points, closed: false)); g.strokePath()
                case .dot(let x, let y, let r):
                    g.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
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
    @ObservationIgnored private var clock: CADisplayLink?
    @ObservationIgnored private var began: CFTimeInterval = 0

    func play(_ motion: InkMotion) {
        stop()
        guard !InkPlay.still, Self.iconsShow else { return }
        self.motion = motion
        InkPlay.note(motion.rawValue, motion.milliseconds)
        let clock = CADisplayLink(target: Beat { [weak self] in self?.tick($0) }, selector: #selector(Beat.tick(_:)))
        clock.add(to: .main, forMode: .common)
        self.clock = clock
    }

    /// The first picture comes with the first look at the clock, so a tab that takes a moment to appear loses nothing.
    private func tick(_ clock: CADisplayLink) {
        if began == 0 { began = clock.timestamp }
        guard let motion else { return stop() }
        let t = (clock.targetTimestamp - began) * 1000 / Double(motion.milliseconds)
        if t >= 1 { stop() } else { picture = InkPlay.picture(motion, at: t, size: AppTabLabel.size) }
    }

    private func stop() {
        clock?.invalidate()
        clock = nil
        began = 0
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

    private final class Beat: NSObject {
        let each: (CADisplayLink) -> Void
        init(_ each: @escaping (CADisplayLink) -> Void) { self.each = each }
        @objc func tick(_ clock: CADisplayLink) { each(clock) }
    }
}

/// The search field's lens. When the last result goes, a red pupil shows in it for a moment and looks left and right.
struct LensIcon: View {
    var size: CGFloat = 20
    var plays: Int
    @State private var run: InkRun?

    var body: some View {
        InkIcon("am-search", size: size).foregroundStyle(Theme.grey)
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
