import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass
import AMCore

/// The app's opening, "One becomes three" (Astra): once in the app's life in memory, on a cold launch that comes to Home. It starts with
/// the first picture of the app, while the app still loads, so that nobody looks at white. Since 31 December 2026 the television of the app's
/// icon comes first, for one second, and its three holes become the drop (LogoArrival, GlossArrival). Once Home is there it works under the
/// opening: a finger, a scroll, a key or anything else that leads somewhere ends the opening and does its job. The numbers are
/// LogoOpening's. It keeps nothing, and all of it is gone once it is over.
@Observable @MainActor
final class Opening {
    static let shared = Opening()
    /// The system started the app for an address: a link, the widget, Spotlight or a suggested essay (AppStart).
    static var forAnAddress = false { didSet { if forAnAddress { shared.skip() } } }

    private(set) var plays: Bool
    /// Its own time since the drop, in milliseconds.
    private(set) var ms = 0.0
    /// And before it, since the first picture of the television. At `lead` the television is gone.
    private(set) var arrival = 0.0
    fileprivate static let lead = LogoArrival.milliseconds
    /// The television's pictures, from the start to the drop.
    @ObservationIgnored fileprivate private(set) var pictures: GlossPictures?
    /// What Home has of the window, and its bar's drawn name, both in the window's points: null until Home is there. They follow a turn of
    /// the device; the time does not start again.
    private(set) var home = CGRect.null
    private(set) var logo = CGRect.null
    /// When Home was there with both, and how long the opening had played.
    private var came: Double?
    /// How long it has played, from the television on.
    @ObservationIgnored private var passed = 0.0
    @ObservationIgnored private var told = 0.0
    @ObservationIgnored private var began: CFTimeInterval = 0
    /// The tabs are there, so what the reader does has something to act on. `early`: what they did before that.
    @ObservationIgnored private var tabs = false
    @ObservationIgnored private var early: String?
    @ObservationIgnored private let clock = InkClock()
    /// The name is about to leave the middle, and the white to draw up behind it.
    private(set) var lifts = false

    private init() {
        // Tests of anything else start on Home at rest. `-uiTestingForce OPENING` asks for it, SLOWOPENING makes it ten times as long.
        let wanted = !TestSwitch.uiTesting || TestSwitch.force("OPENING")
        plays = wanted && !InkPlay.still && !Self.forAnAddress
            && LastPlace.read(LastPlace.openScreen) == nil && (LastPlace.read(LastPlace.tab) ?? AppTab.home.rawValue) == AppTab.home.rawValue
        guard plays else { return }
        // The tests of the drop have its clock alone, and begin with it.
        if TestSwitch.openingAt.map({ $0 >= 0 }) ?? TestSwitch.force("SLOWOPENING") { passed = Self.lead; arrival = Self.lead } else { pictures = GlossPictures() }
        // A reader who leaves, also while the app loads, does not find it on the way back.
        for name in [UIApplication.willResignActiveNotification, UIApplication.didEnterBackgroundNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.end("away") }
            }
        }
    }

    /// Its first picture stands on the screen.
    func start() {
        guard plays, began == 0 else { return }
        began = CACurrentMediaTime()
        OpeningRecord.shared.began += 1
        clock.run(3600) { [weak self] t in
            guard let self, plays else { return }
            // While the app loads it can miss many pictures in a row. The opening then plays that much later and skips nothing.
            passed += min((t * 3_600_000 - told) / slow, 50)
            told = t * 3_600_000
            if let at = TestSwitch.openingAt { passed = min(passed, Self.lead + at) }
            if arrival < Self.lead {
                arrival = min(passed, Self.lead)
                if arrival == Self.lead { pictures = nil }
            }
            let now = LogoOpening.moment(max(0, passed - Self.lead), home: came.map { max(0, $0 - Self.lead) })
            if now != ms { ms = now }
            if now >= LogoOpening.lifts, !lifts { lifts = true }
            if now >= LogoOpening.milliseconds { end("done") }
        }
    }

    /// The tabs come now, on Home, with no address and no screen to bring back.
    func homeComes() {
        guard plays else { return }
        tabs = true
        if let early { return end(early) }
        // Whatever happens, Home never stays covered.
        DispatchQueue.main.asyncAfter(deadline: .now() + ((Self.lead + LogoOpening.milliseconds) * slow + 1500 + (TestSwitch.openingAt == nil ? 0 : 20_000)) / 1000) { [weak self] in self?.end("late") }
    }

    func place(home: CGRect? = nil, logo: CGRect? = nil) {
        guard plays else { return }
        if let home { self.home = home }
        if let logo { self.logo = logo }
        if came == nil, self.home.width > 1, self.logo.width > 1 { came = passed }
    }

    /// Home's own places, with how far the picture has gone over to them from those it began with.
    var settled: (home: CGRect, logo: CGRect, part: Double)? {
        came.map { (home, logo, LogoOpening.portion(passed, $0, $0 + 240)) }
    }

    /// The reader did something. While the app loads there is nothing it could act on: the opening then ends as Home comes.
    func input(_ what: String) {
        if tabs { end(what) } else if plays { early = what }
    }

    /// The app went somewhere. What it puts in its place while it loads, such as the card that stood open on Home, does not count.
    func way() { if tabs { end("a way") } }

    /// There is something else to see first in this launch.
    func skip() { end("another screen") }

    /// Over, at once. Nothing brings it back.
    func end(_ why: String) {
        guard plays else { return }
        plays = false
        clock.stop()
        pictures = nil
        let since = began == 0 ? 0 : (CACurrentMediaTime() - began) * 1000 / slow
        OpeningRecord.shared.ended = "\(why) at \(Int(arrival < Self.lead ? arrival - Self.lead : ms)) of \(Int(since))"
    }
    private var slow: Double { TestSwitch.force("SLOWOPENING") ? 10 : 1 / LogoArrival.rate }
}

/// Over the whole app while the opening plays.
struct OpeningOverlay: View {
    @Environment(AppModel.self) private var model
    /// An iPad on its side has the system's column of tabs beside Home, and the opening covers it too: one white from edge to edge.
    /// Were the white and the name to follow Home alone, the column would stand beside them as soon as the tabs came.
    static let overTheSidebar = UIDevice.current.userInterfaceIdiom == .pad

    var body: some View {
        if Opening.shared.plays {
            OpeningPicture()
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)        // as the bar's name
                .background(InputWatch())
                .background { if !(Opening.shared.lifts && Self.overTheSidebar) { KeyWatch() } }
                .allowsHitTesting(false).accessibilityHidden(true)
                .overlay { if Opening.shared.arrival < Opening.lead { TouchStop().ignoresSafeArea().accessibilityHidden(true) } }
                .onAppear { Opening.shared.start() }
                .onChange(of: [model.tab.rawValue, model.openScreenKey, model.openHomeCard, "\(model.showSearch) \(model.showSettings) \(model.backToTop.count)"] as [String?]) {
                    Opening.shared.way()
                }
        }
    }
}

private struct OpeningPicture: View {
    /// The height of the bar's name (BarLogo), for the time before the bar is there.
    private func arrivalView(_ opening: Opening, name: LogoOpening.Place) -> GlossArrival {
        let d = LogoOpening.drops(at: 0)[0]
        let k: Double = name.width / 2203.0
        let x: Double = name.x + (d.x - 1101.5) * k
        let y: Double = name.y + (d.y - 138.0) * k
        let target = LogoArrival.Dot(x: x, y: y, reach: d.rx * k)
        return GlossArrival(ms: opening.arrival, pictures: opening.pictures, drop: target)
    }

    @ScaledMetric(relativeTo: .headline) private var bar: CGFloat = 16

    var body: some View {
        GeometryReader { g in
            let opening = Opening.shared, ms = opening.ms, all = g.frame(in: .global), safe = g.safeAreaInsets
            let window = CGRect(x: 0, y: 0, width: all.width + safe.leading + safe.trailing, height: all.height + safe.top + safe.bottom)
            let real = opening.settled
            let page = Double(safe.leading)...Double(max(safe.leading, window.width - safe.trailing)), pad = OpeningOverlay.overTheSidebar
            let first = LogoOpening.place(at: 0, column: page, height: window.height,
                                          home: .init(x: 0, y: 0, width: bar * 2203 / 276))
            let name = real.map { r in
                first.toward(LogoOpening.place(at: ms, column: pad ? page : Double(r.home.minX)...Double(r.home.maxX), height: window.height,
                                               home: .init(x: r.logo.midX, y: r.logo.midY, width: r.logo.width)), r.part)
            } ?? first
            let veil = LogoOpening.veil(at: ms, height: window.height, name: name), clear = LogoOpening.clear(at: ms)
            let home = pad ? window : real?.home ?? window, logo = real?.logo ?? .zero
            let _ = OpeningRecord.shared.drew(CGRect(x: name.x - name.width / 2, y: name.y - name.width * 138 / 2203,
                                                     width: name.width, height: name.width * 276 / 2203))
            ZStack(alignment: .topLeading) {
                VStack(spacing: 0) {
                    Theme.paper.frame(height: max(0, veil.foot))
                    LinearGradient(colors: [Theme.paper, Theme.paper.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: veil.fade)
                }
                .frame(width: home.width, height: window.height, alignment: .top).clipped()
                .opacity(veil.clear).offset(x: home.minX)
                // The bar's own name stays covered until the moving one lies on it. Then it stands there whole and the moving one fades:
                // were the cover to fade too, as in Astra's preview, the name would turn grey for a moment.
                Theme.paper.frame(width: logo.width + 4, height: logo.height + 3)
                    .offset(x: logo.minX - 2, y: logo.minY - 1.5).opacity(clear < 1 ? 0 : 1)
                ZStack {
                    ZStack {
                        LogoInk.Letters()
                        // Each i gives way under its dot, with its foot on the line.
                        ForEach(LogoOpening.dots.indices, id: \.self) { i in
                            let give = LogoOpening.give(i, at: ms)
                            LogoInk.Stem(i: i).scaleEffect(x: give.wide, y: give.tall,
                                                           anchor: UnitPoint(x: LogoOpening.dots[i] / 2203, y: LogoOpening.foot / 276))
                        }
                    }
                    .opacity(LogoOpening.letters(at: ms))
                    OpeningDrops(ms: ms)
                }
                .foregroundStyle(Theme.ink)
                .frame(width: name.width, height: name.width * 276 / 2203)
                .position(x: name.x, y: name.y).opacity(clear)
                if opening.arrival < Opening.lead {
                    arrivalView(opening, name: name)
                        .frame(width: window.width, height: window.height)
                        // Settle onto the actual SwiftUI drop during the last two frames, including its pixel rounding.
                        .opacity(1 - LogoOpening.portion(opening.arrival, Opening.lead - 48, Opening.lead))
                }
            }
            .frame(width: window.width, height: window.height)
            .offset(x: -all.minX, y: -all.minY)
        }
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

/// Hears a finger and a scroll with a trackpad or a wheel, anywhere in the window, and takes nothing from them: what lies under them
/// gets all of it. A pointer that only moves is no wish to go on.
private struct InputWatch: UIViewRepresentable {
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

    /// A pan alone is told of scrolls. It never begins: it only listens.
    private final class Ear: UIPanGestureRecognizer {
        override init(target: Any?, action: Selector?) {
            super.init(target: target, action: action)
            allowedScrollTypesMask = .all
            cancelsTouchesInView = false
            delaysTouchesEnded = false
        }
        override func shouldReceive(_ event: UIEvent) -> Bool {
            if event.type == .scroll || event.type == .transform { Opening.shared.input("a scroll"); return false }
            return super.shouldReceive(event)
        }
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            state = .failed
            Opening.shared.input("a finger")
        }
        override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
        override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
    }
}

/// While the television is in sight a finger that comes down ends the opening and does nothing else: a reader taps the eyes, and not the card
/// under them that they cannot see. The finger is this view's until it lifts. A scroll with a trackpad or a wheel, a key and VoiceOver go to Home.
private struct TouchStop: UIViewRepresentable {
    func makeUIView(context: Context) -> Stop { Stop() }
    func updateUIView(_ v: Stop, context: Context) {}

    final class Stop: UIView {
        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            guard event?.type == .touches, !UIAccessibility.isVoiceOverRunning else { return nil }
            return bounds.contains(point) ? self : nil
        }
    }
}

/// Hears a key: it comes here first and goes on to the app. While this stands the system has the keys' focus on it, and an iPad's
/// column of tabs shows Home in grey. So on an iPad it goes before the white draws up from the column, and Home is red there at once.
/// A key in that last half second goes to the app alone.
private struct KeyWatch: UIViewRepresentable {
    func makeUIView(context: Context) -> Listener {
        let v = Listener()
        v.isUserInteractionEnabled = false
        return v
    }
    func updateUIView(_ v: Listener, context: Context) {}

    final class Listener: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { DispatchQueue.main.async { [weak self] in _ = self?.becomeFirstResponder() } }
        }
        override var canBecomeFirstResponder: Bool { true }
        /// It never brings a keyboard.
        private let noKeyboard = UIView(frame: .zero)
        override var inputView: UIView? { noKeyboard }
        override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
            super.pressesBegan(presses, with: event)
            Opening.shared.input("a key")
        }
    }
}

/// Knows before the first picture whether the system started the app for an address. SwiftUI hands the address itself over later.
final class AppStart: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        if !options.urlContexts.isEmpty || !options.userActivities.isEmpty { Opening.forAnAddress = true }
        return UISceneConfiguration(name: nil, sessionRole: session.role)
    }
}

/// UI tests only: how often the opening began, how it ended, at which of its moments and how long after its start, whether its view is
/// still in the window, where it last drew the name, and whether the system named an address at the start.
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
        String(format: "began %d; ended %@; stands %@; name %.2f %.2f %.2f %.2f; pictures %d; address %@", began, ended, stands ? "yes" : "no",
               name.minX, name.minY, name.width, name.height, pictures, Opening.forAnAddress ? "yes" : "no")
    }
}
