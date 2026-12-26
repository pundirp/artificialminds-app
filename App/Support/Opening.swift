import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass
import AMCore

/// The app's opening, "One becomes three" (Astra): once in the app's life in memory, on a cold launch that comes to Home. Home is there
/// and works under it from its first moment: a finger, or anything else that leads somewhere, ends the opening and does its job. The
/// numbers are LogoOpening's. It keeps nothing, and all of it is gone once it is over.
@Observable @MainActor
final class Opening {
    static let shared = Opening()
    /// The system started the app for an address: a link, the widget, Spotlight or a suggested essay (AppStart).
    static var forAnAddress = false

    /// This launch is to have it, as far as can be told before Home is there. Then nothing stands on the white before it.
    @ObservationIgnored private(set) var expected: Bool
    private(set) var plays = false
    /// The time since its first picture, in milliseconds.
    private(set) var ms = 0.0
    /// What Home has of the window, and its bar's drawn name, both in the window's points. They follow a turn of the device; the time does not start again.
    private(set) var home = CGRect.null
    private(set) var logo = CGRect.null
    @ObservationIgnored private let clock = InkClock()

    private init() {
        // Tests of anything else start on Home at rest. `-uiTestingForce OPENING` asks for it, SLOWOPENING makes it ten times as long.
        let wanted = !TestSwitch.uiTesting || TestSwitch.force("OPENING")
        expected = wanted && !InkPlay.still && !Self.forAnAddress
            && LastPlace.read(LastPlace.openScreen) == nil && (LastPlace.read(LastPlace.tab) ?? AppTab.home.rawValue) == AppTab.home.rawValue
    }

    /// The tabs come now, on Home, with no address and no screen to bring back.
    func begin() {
        BreakLog.say("begin, expected \(expected), for an address \(Self.forAnAddress), system still \(UIAccessibility.isReduceMotionEnabled)")
        guard expected else { return }
        expected = false
        plays = true
        OpeningRecord.shared.began += 1
        // Whatever happens, Home never stays covered.
        DispatchQueue.main.asyncAfter(deadline: .now() + (length + 1500) / 1000) { [weak self] in self?.end("late") }
    }

    /// There is something else to see first in this launch.
    func skip() { expected = false; end("another screen") }

    /// Over, at once. Nothing brings it back.
    func end(_ why: String) {
        guard plays else { return }
        plays = false
        clock.stop()
        let passed = started == 0 ? 0 : (CACurrentMediaTime() - started) * 1000 * LogoOpening.milliseconds / length
        BreakLog.say("ended \(why), home \(home), logo \(logo)")
        OpeningRecord.shared.ended = "\(why) at \(Int(ms)) of \(Int(passed))"
    }

    func place(home: CGRect? = nil, logo: CGRect? = nil) {
        guard plays else { return }
        if let home { self.home = home }
        if let logo { self.logo = logo }
        guard started == 0, self.home.width > 1, self.logo.width > 1 else { return }
        started = CACurrentMediaTime()
        clock.run(length / 1000) { [weak self] t in
            guard let self, plays else { return }
            ms = t * LogoOpening.milliseconds
            if t >= 1 { end("done") }
        }
    }
    @ObservationIgnored private var started: CFTimeInterval = 0
    private var length: Double { LogoOpening.milliseconds * (TestSwitch.force("SLOWOPENING") ? 10 : 1) }
}

/// Over the tabs while the opening plays.
struct OpeningOverlay: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        if Opening.shared.plays {
            OpeningPicture()
                .background(FingerWatch())
                .allowsHitTesting(false).accessibilityHidden(true)
                .onChange(of: [model.tab.rawValue, model.openScreenKey, model.openHomeCard, "\(model.showSearch) \(model.showSettings) \(model.backToTop.count)"] as [String?]) {
                    Opening.shared.end("a way")
                }
                .onChange(of: scenePhase) { _, phase in if phase == .background { Opening.shared.end("away") } }
        }
    }
}

private struct OpeningPicture: View {
    var body: some View {
        GeometryReader { g in
            let opening = Opening.shared, ms = opening.ms, all = g.frame(in: .global)
            if opening.home.isNull || opening.logo.isNull { Theme.paper } else {
                let home = opening.home.offsetBy(dx: -all.minX, dy: -all.minY), logo = opening.logo.offsetBy(dx: -all.minX, dy: -all.minY)
                let name = LogoOpening.place(at: ms, column: home.minX...home.maxX, height: all.height,
                                             home: .init(x: logo.midX, y: logo.midY, width: logo.width))
                let veil = LogoOpening.veil(at: ms, height: all.height, name: name), clear = LogoOpening.clear(at: ms)
                let _ = OpeningRecord.shared.drew(CGRect(x: name.x - name.width / 2 + all.minX, y: name.y - name.width * 138 / 2203 + all.minY,
                                                         width: name.width, height: name.width * 276 / 2203))
                ZStack(alignment: .topLeading) {
                    VStack(spacing: 0) {
                        Theme.paper.frame(height: max(0, veil.foot))
                        LinearGradient(colors: [Theme.paper, Theme.paper.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: veil.fade)
                    }
                    .frame(width: home.width, height: all.height, alignment: .top).clipped()
                    .opacity(veil.clear).offset(x: home.minX)
                    // The bar's own name stays covered until the moving one lies on it. Then it stands there whole and the moving one fades:
                    // were the cover to fade too, as in Astra's preview, the name would turn grey for a moment.
                    Theme.paper.frame(width: logo.width + 4, height: logo.height + 3)
                        .offset(x: logo.minX - 2, y: logo.minY - 1.5).opacity(clear < 1 ? 0 : 1)
                    ZStack {
                        LogoInk.Letters().opacity(LogoOpening.letters(at: ms))
                        OpeningDrops(ms: ms)
                    }
                    .foregroundStyle(Theme.ink)
                    .frame(width: name.width, height: name.width * 276 / 2203)
                    .position(x: name.x, y: name.y).opacity(clear)
                }
            }
        }
        .ignoresSafeArea()
        .transaction { $0.animation = nil }
    }
}

/// The three drops and the ink between them, in the drawing of the name.
private struct OpeningDrops: View {
    var ms: Double
    var body: some View {
        let drops = LogoOpening.drops(at: ms)
        ZStack {
            ForEach(drops.indices, id: \.self) { i in Ink(drop: drops[i]) }
            ForEach(0..<2, id: \.self) { i in Ink(neck: LogoOpening.neck(drops[i], drops[i + 1])) }
        }
    }

    private struct Ink: Shape {
        var drop: LogoOpening.Drop?
        var neck: [Double] = []
        func path(in r: CGRect) -> Path {
            let k = r.width / 2203
            func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + x * k, y: r.minY + y * k) }
            return Path { p in
                if let d = drop { LogoInk.dot(in: &p, wide: d.wide, tall: d.tall) { at(d.x + $0, d.y + $1) } }
                guard neck.count == 28 else { return }
                func point(_ i: Int) -> CGPoint { at(neck[i], neck[i + 1]) }
                p.move(to: point(0))
                p.addCurve(to: point(6), control1: point(2), control2: point(4))
                p.addCurve(to: point(12), control1: point(8), control2: point(10))
                p.addLine(to: point(14))
                p.addCurve(to: point(20), control1: point(16), control2: point(18))
                p.addCurve(to: point(26), control1: point(22), control2: point(24))
                p.closeSubpath()
            }
        }
    }
}

/// Hears a finger come down anywhere in the window and takes nothing from it: what lies under the finger gets the whole touch.
private struct FingerWatch: UIViewRepresentable {
    func makeUIView(context: Context) -> Finder {
        let v = Finder()
        v.isUserInteractionEnabled = false
        return v
    }
    func updateUIView(_ v: Finder, context: Context) {}

    final class Finder: UIView {
        private let ear = Ear(target: nil, action: nil)
        override func didMoveToWindow() {
            super.didMoveToWindow()
            ear.view?.removeGestureRecognizer(ear)
            window?.addGestureRecognizer(ear)
            guard AppModel.uiTesting else { return }
            let there = window != nil
            DispatchQueue.main.async { OpeningRecord.shared.stands = there }
        }
    }

    private final class Ear: UIGestureRecognizer {
        override init(target: Any?, action: Selector?) {
            super.init(target: target, action: action)
            cancelsTouchesInView = false
            delaysTouchesEnded = false
        }
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            state = .failed
            Opening.shared.end("a finger")
        }
        override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
        override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
    }
}

/// Knows before the first picture whether the system started the app for an address. SwiftUI hands the address itself over later.
final class AppStart: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        BreakLog.say("configuration asked, \(options.urlContexts.count) addresses, \(options.userActivities.count) activities")
        if !options.urlContexts.isEmpty || !options.userActivities.isEmpty { Opening.forAnAddress = true }
        return UISceneConfiguration(name: nil, sessionRole: session.role)
    }
}

/// UI tests only: how often the opening began, how it ended, at which of its moments and how long after its start, where it last drew the name, and whether its view is still in the window.
@Observable @MainActor
final class OpeningRecord {
    static let shared = OpeningRecord()
    var began = 0
    var ended = "not"
    var stands = false
    @ObservationIgnored private var name = CGRect.zero
    @ObservationIgnored private var pictures = 0
    func drew(_ r: CGRect) { if AppModel.uiTesting { name = r; pictures += 1 } }
    var words: String {
        String(format: "began %d; ended %@; stands %@; name %.2f %.2f %.2f %.2f; pictures %d", began, ended, stands ? "yes" : "no",
               name.minX, name.minY, name.width, name.height, pictures)
    }
}

/// Scratch branch of the second reader only: what happened at the start, in milliseconds since the first line.
@MainActor enum BreakLog {
    static var lines: [String] = [], zero = CACurrentMediaTime()
    static func say(_ s: String) { if AppModel.uiTesting { lines.append("\(Int((CACurrentMediaTime() - zero) * 1000)) " + s) } }
}
