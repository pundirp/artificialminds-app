import SwiftUI
import UIKit
import AMCore

/// The line that stands for the whole collection, with its grip: the website's `#measure` (stillpoint/collection.html,
/// 23 December 2026), with its sizes, its times and its words.
/// - The grip stands at the place of the picture on show, its middle 17 points or more inside the line's ends.
/// - Held, it is black and stays under the hand. A small picture with its number stands over the finger. The large picture
///   stays as it is, and changes once when the finger lifts. A press on the grip alone changes nothing; a press beside it
///   goes to that place. A drag that the system takes away changes nothing.
/// - A pointer that rests over the line (an iPad) shows the picture alone over it, and the number and title under it.
/// - For VoiceOver the line is one adjustable control.
struct PictureLine: View {
    @Environment(AppModel.self) private var model
    var pictures: [Picture]
    var index: Int
    /// The window's width, and the width of the row under the line, whose arrows stand at its two ends.
    var window: CGFloat
    var row: CGFloat
    /// A hand is at the line: its own number shows, so the one in the row steps aside.
    @Binding var reading: Bool
    var go: (Int) -> Void

    struct Hand: Equatable {
        var x: CGFloat
        var n: Int
        var held: Bool
        var finger: Bool
        /// A pointer that rests over the grip.
        var over = false
    }
    @State private var hand: Hand?
    @State private var peek = Peek()
    @State private var wordsWidth: CGFloat = 60
    @ScaledMetric(relativeTo: .body) private var card: CGFloat = 68

    /// The line's room in the row's layout. The grip is taller and the hand's band taller still: both stand over it.
    static let strip: CGFloat = 12
    static let inset: CGFloat = 17
    private static let glide = Animation.timingCurve(0.2, 0.6, 0.3, 1, duration: 0.45 * Calm.second)

    /// As long as the website's: 84 percent of a narrow window, 56 percent of a wide one.
    static func length(in window: CGFloat) -> CGFloat { window < 780 ? min(window * 0.84, 440) : min(window * 0.56, 500) }

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, left = g.frame(in: .global).minX
            let held = hand?.held == true
            let x = held ? hand?.x ?? 0 : place(index, w)
            ZStack(alignment: .topLeading) {
                Group {
                    Rectangle().fill(Theme.hair).frame(height: 1).scaleEffect(y: hand == nil ? 1 : 2)
                        .animation(Calm.on ? nil : .easeOut(duration: 0.2), value: hand == nil)
                        .offset(y: LineTouch.line - 0.5)
                    Grip(held: held, travels: hand != nil, first: x < Self.inset + 13, last: x > w - Self.inset - 13)
                        // The way to a new place alone takes time. With `.animation(value:)` over all of it, the points beside
                        // the grip and its color took times of their own, and flew apart as the finger lifted (seen on film).
                        .animation(held || Calm.on ? nil : Self.glide) { $0.offset(x: x - 17, y: LineTouch.line - 11) }
                    if let hand {
                        if !hand.held, !hand.over {
                            Rectangle().fill(Theme.ink).frame(width: 1, height: 11).position(x: hand.x, y: LineTouch.line)
                        }
                        if hand.held || hand.n != index { small(hand, left: left) }
                        if !hand.finger { words(hand, w) }
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                LineTouch(grip: x, corner: max(0, PictureViewer.arrowWidth - (row - w) / 2),
                          value: "Picture \(index + 1) of \(pictures.count), \(pictures.indices.contains(index) ? pictures[index].title : "")",
                          touch: { touched($0, $1, finger: $2, w) }, step: { step($0) })
            }
        }
        .frame(height: LineTouch.height)
        .padding(.top, Self.strip / 2 - LineTouch.line)
        .padding(.bottom, Self.strip / 2 - (LineTouch.height - LineTouch.line))
        .onChange(of: hand == nil) { _, gone in reading = !gone }
        // A turn of the phone during a drag puts the row in another place. SwiftUI resets this line by itself there, as far as a
        // test can see (24 December 2026). This makes sure of it.
        .onDisappear { reading = false }
    }

    // MARK: Places and pictures

    private func place(_ k: Int, _ w: CGFloat) -> CGFloat {
        Self.inset + (w - 2 * Self.inset) * CGFloat(k) / CGFloat(max(1, pictures.count - 1))
    }
    private func inside(_ x: CGFloat, _ w: CGFloat) -> CGFloat { min(max(Self.inset, w - Self.inset), max(Self.inset, x)) }
    private func number(at x: CGFloat, _ w: CGFloat) -> Int {
        let run = w - 2 * Self.inset
        guard run > 0 else { return index }
        return min(pictures.count - 1, max(0, Int(((inside(x, w) - Self.inset) / run * CGFloat(pictures.count - 1)).rounded())))
    }

    private func touched(_ what: LineTouch.Event, _ x: CGFloat, finger: Bool, _ w: CGFloat) {
        guard !pictures.isEmpty else { return }
        switch what {
        case .hold:
            hand = Hand(x: inside(x, w), n: number(at: x, w), held: true, finger: finger)
        case .rest:
            let over = abs(x - place(index, w)) <= Self.inset, n = over ? index : number(at: x, w)
            hand = Hand(x: place(n, w), n: n, held: false, finger: false, over: over)
        case .lift:
            // The picture first, while the grip is still held, so the grip never sets out for its old place.
            let n = number(at: x, w)
            if n != index { go(n) }
            hand = nil
        case .away:
            hand = nil
        }
        if let hand { peek.want(hand.n, pictures, model) } else { peek.stop() }
    }

    private func step(_ by: Int) {
        if pictures.indices.contains(index + by) { go(index + by) }
    }

    // MARK: The small picture and the words

    /// Over the hand, inside the window: the small picture, and under a finger its number.
    private func small(_ hand: Hand, left: CGFloat) -> some View {
        let n = pictures.indices.contains(peek.shown ?? -1) ? peek.shown! : hand.n
        let p = pictures[n], k = 56 / max(p.aspect, 1)
        return Color.clear.frame(width: 1, height: 1)
            .overlay(alignment: .bottom) {
                VStack(spacing: 4) {
                    Group {
                        if let image = peek.image { Image(uiImage: image).resizable() } else { p.waitingColour.opacity(0.22) }
                    }
                    .frame(width: k * p.aspect, height: k)
                    .frame(width: 56, height: 56)
                    .accessibilityIgnoresInvertColors()
                    if hand.finger { count(n) }
                }
                .padding(.horizontal, 5).padding(.top, 5).padding(.bottom, hand.finger ? 4 : 5)
                .frame(width: hand.finger ? max(68, card) : 68)
                .background(Theme.paper, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.hair, lineWidth: 1) }
                .shadow(color: Theme.ink.opacity(0.12), radius: 3, y: 2)
                .fixedSize()
            }
            .offset(x: min(window - left - max(68, card) / 2 - 4, max(max(68, card) / 2 + 4 - left, hand.x)),
                    y: LineTouch.line - (hand.finger ? 34 : 20) - 1)
            .transaction { $0.animation = nil }
    }

    /// Under the line, for a pointer: the number and, where there is room, the title of the picture it points at.
    private func words(_ hand: Hand, _ w: CGFloat) -> some View {
        let clear = PictureViewer.arrowWidth - (row - w) / 2 + wordsWidth / 2 + 4
        return Color.clear.frame(width: 1, height: 1)
            .overlay(alignment: .top) {
                VStack(spacing: 1) {
                    count(hand.n)
                    if window >= 780, pictures.indices.contains(hand.n) {
                        Text(pictures[hand.n].title).font(Theme.serif(11.5).italic()).foregroundStyle(Theme.grey)
                            .lineLimit(1).frame(maxWidth: 300)
                    }
                }
                .fixedSize()
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { wordsWidth = $0 }
            }
            .offset(x: clear < w - clear ? min(w - clear, max(clear, hand.x)) : w / 2, y: LineTouch.line + 14)
            .transaction { $0.animation = nil }
    }

    private func count(_ n: Int) -> some View {
        Text("\(n + 1) of \(pictures.count)").font(Theme.serif(13).lowercaseSmallCaps().monospacedDigit())
            .tracking(0.8).foregroundStyle(Theme.red).lineLimit(1).fixedSize()
    }
}

/// The grip: 34 by 22 points, three columns of two dots, white at rest and black while it is held. The two small points
/// beside it say which way it goes; near an end of the line the one that points out of it is left out.
private struct Grip: View {
    var held: Bool
    var travels: Bool
    var first: Bool
    var last: Bool

    var body: some View {
        Capsule().fill(held ? Theme.ink : Theme.paper)
            .overlay { Capsule().strokeBorder(held ? Theme.ink : Color(hex: 0x8A8A8A), lineWidth: 1) }
            .overlay {
                VStack(spacing: 2.2) {
                    ForEach(0..<2, id: \.self) { _ in
                        HStack(spacing: 2.2) { ForEach(0..<3, id: \.self) { _ in Circle().frame(width: 2.8, height: 2.8) } }
                    }
                }
                .foregroundStyle(held ? Theme.paper : Theme.ink)
            }
            .frame(width: 34, height: 22)
            .shadow(color: Theme.ink.opacity(held ? 0.22 : 0.12), radius: held ? 3 : 1, y: held ? 2 : 1)
            .shadow(color: Theme.ink.opacity(held ? 0 : 0.07), radius: 3.5, y: 3)
            .overlay(alignment: .leading) { point.animation(fade) { $0.opacity(travels && !first ? 1 : 0) }.offset(x: -10) }
            .overlay(alignment: .trailing) { point.rotationEffect(.degrees(180)).animation(fade) { $0.opacity(travels && !last ? 1 : 0) }.offset(x: 10) }
    }

    private var fade: Animation? { Calm.on ? nil : .easeOut(duration: 0.2 * Calm.second) }

    private var point: some View {
        Path { p in
            p.move(to: CGPoint(x: 3.5, y: 0)); p.addLine(to: CGPoint(x: 0, y: 3.5)); p.addLine(to: CGPoint(x: 3.5, y: 7))
        }
        .stroke(Theme.ink, lineWidth: 1.25).frame(width: 3.5, height: 7)
    }
}

/// The small picture for the place under the hand: the gallery's own copy, which the device holds. One is unpacked at a
/// time, always the newest one asked for, so an older picture never comes after a newer one. On the move the card may show
/// a picture up to two places back, with that picture's own number.
@MainActor @Observable
private final class Peek {
    private(set) var shown: Int?
    private(set) var image: UIImage?
    @ObservationIgnored private var wanted: Int?
    @ObservationIgnored private var way = 1
    @ObservationIgnored private var missing = Set<Int>()
    @ObservationIgnored private var work: Task<Void, Never>?

    func want(_ n: Int, _ pictures: [Picture], _ model: AppModel) {
        guard n != wanted else { return }
        if let wanted { way = n > wanted ? 1 : -1 }
        wanted = n
        show(pictures, model)
        guard work == nil else { return }
        work = Task { [weak self] in
            while let self, let next = self.next(pictures, model) {
                if let fetcher = model.fetcher {
                    let url = pictures[next].smallFile
                    for t in DecodedPictures.warm([(url, model.listedHash(url))], fetcher) { await t.value }
                }
                if self.picture(next, pictures, model) == nil { self.missing.insert(next) }
                self.show(pictures, model)
            }
            self?.work = nil
        }
    }

    func stop() { wanted = nil; shown = nil; image = nil; missing = [] }

    /// The picture under the hand, then the next two on its way.
    private func next(_ pictures: [Picture], _ model: AppModel) -> Int? {
        guard let wanted else { return nil }
        return [wanted, wanted + way, wanted + 2 * way].first {
            pictures.indices.contains($0) && !missing.contains($0) && picture($0, pictures, model) == nil
        }
    }

    private func picture(_ n: Int, _ pictures: [Picture], _ model: AppModel) -> UIImage? {
        guard pictures.indices.contains(n) else { return nil }
        return DecodedPictures.atHand(pictures[n].smallFile, model.listedHash(pictures[n].smallFile))
    }

    private func show(_ pictures: [Picture], _ model: AppModel) {
        guard let wanted else { return }
        for back in 0..<(missing.contains(wanted) ? 1 : 3) {
            if let here = picture(wanted - back * way, pictures, model) {
                shown = wanted - back * way
                image = here
                return
            }
        }
        shown = wanted
        image = nil
    }
}

/// The band a hand can land on: 44 points high along the whole line. Under the line's two ends stand the arrows, which keep
/// all of their own room, so there the band stands higher. A view of UIKit's, because it tells a touch that lifts from one that
/// the system takes away.
private struct LineTouch: UIViewRepresentable {
    enum Event { case hold, lift, away, rest }
    static let height: CGFloat = 60
    /// Where the line runs in this view, from its top.
    static let line: CGFloat = 38

    var grip: CGFloat
    /// How far the arrows reach in under the line at each end.
    var corner: CGFloat
    var value: String
    var touch: (Event, CGFloat, Bool) -> Void
    var step: (Int) -> Void

    func makeUIView(context: Context) -> Band { Band() }
    func updateUIView(_ band: Band, context: Context) {
        band.grip = grip; band.corner = corner; band.touch = touch; band.step = step
        band.accessibilityValue = value
    }

    final class Band: UIView, UIPointerInteractionDelegate {
        var grip: CGFloat = 0
        var corner: CGFloat = 0
        var touch: (Event, CGFloat, Bool) -> Void = { _, _, _ in }
        var step: (Int) -> Void = { _ in }
        private weak var hand: UITouch?
        private var holding = false
        private var finger = true
        /// From the hand to the grip's middle, kept for the whole drag.
        private var off: CGFloat = 0
        /// Where a hand came down on the grip, until it has moved: pictures stand 3 points apart on a phone, and a finger that
        /// only presses rolls about as far. nil for a press beside the grip, which goes to its place.
        private var pressed: CGFloat?
        private static let roll: CGFloat = 4

        init() {
            super.init(frame: .zero)
            backgroundColor = .clear
            isAccessibilityElement = true
            accessibilityTraits = .adjustable
            accessibilityIdentifier = "viewer-line"
            accessibilityLabel = Words.whereInCollection
            addGestureRecognizer(UIHoverGestureRecognizer(target: self, action: #selector(hover(_:))))
            addInteraction(UIPointerInteraction(delegate: self))
            NotificationCenter.default.addObserver(self, selector: #selector(leave), name: UIApplication.willResignActiveNotification, object: nil)
            if TestSwitch.force("LINECANCEL") {
                // Takes the touch away after 2.5 s, as the system does when a gesture of its own begins.
                let g = UILongPressGestureRecognizer(target: self, action: #selector(taken))
                g.minimumPressDuration = 2.5
                g.allowableMovement = 10_000
                addGestureRecognizer(g)
            }
        }
        required init?(coder: NSCoder) { fatalError("not from a file") }

        override func point(inside p: CGPoint, with event: UIEvent?) -> Bool {
            guard p.x >= 0, p.x <= bounds.width else { return false }
            let up = p.x < corner || p.x > bounds.width - corner
            return p.y >= (up ? 0 : Self.middle) && p.y <= (up ? 44 : Self.middle + 44)
        }

        // MARK: A finger or a pressed pointer

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard !holding, let t = touches.first else { return }
            hand = t
            holding = true
            finger = t.type == .direct
            let x = t.location(in: self).x
            pressed = abs(x - grip) <= (finger ? 22 : PictureLine.inset) ? x : nil
            off = pressed != nil ? grip - x : 0
            touch(.hold, x + off, finger)
            if TestSwitch.force("LINETURN"), let scene = window?.windowScene {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight)) }
            }
        }
        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard holding, let t = hand, touches.contains(t) else { return }
            let x = t.location(in: self).x
            if let pressed, abs(x - pressed) <= Self.roll { return }
            pressed = nil
            touch(.hold, x + off, finger)
        }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard holding, let t = hand, touches.contains(t) else { return }
            holding = false
            let x = t.location(in: self).x
            if let pressed, abs(x - pressed) <= Self.roll { return touch(.away, 0, finger) }
            touch(.lift, x + off, finger)
        }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { leave() }
        override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { leave() } }
        @objc private func leave() {
            guard holding else { return }
            holding = false
            touch(.away, 0, finger)
        }
        @objc private func taken() {}

        // MARK: A pointer that rests

        @objc private func hover(_ g: UIHoverGestureRecognizer) {
            guard !holding else { return }
            switch g.state {
            case .began, .changed: touch(.rest, g.location(in: self).x, false)
            default: touch(.away, 0, false)
            }
        }
        // Over the line the pointer itself is hidden, as on the website: the line draws its own mark. Over the grip it shows.
        func pointerInteraction(_ i: UIPointerInteraction, regionFor request: UIPointerRegionRequest, defaultRegion: UIPointerRegion) -> UIPointerRegion? {
            if abs(request.location.x - grip) <= PictureLine.inset {
                return UIPointerRegion(rect: CGRect(x: grip - PictureLine.inset, y: 0, width: PictureLine.inset * 2, height: bounds.height), identifier: "grip")
            }
            return UIPointerRegion(rect: bounds, identifier: "line")
        }
        func pointerInteraction(_ i: UIPointerInteraction, styleFor region: UIPointerRegion) -> UIPointerStyle? {
            region.identifier == AnyHashable("line") ? .hidden() : nil
        }

        // MARK: VoiceOver

        override var accessibilityFrame: CGRect {
            get { UIAccessibility.convertToScreenCoordinates(CGRect(x: 0, y: Self.middle, width: bounds.width, height: 44), in: self) }
            set {}
        }
        private static let middle = LineTouch.line - 22
        override func accessibilityIncrement() { step(1) }
        override func accessibilityDecrement() { step(-1) }
        /// A double tap would press the line's middle, picture 50.
        override func accessibilityActivate() -> Bool { true }
    }
}

/// The reader has asked the system for less motion.
@MainActor
enum Calm {
    static var on: Bool { UIAccessibility.isReduceMotionEnabled || TestSwitch.still }
    /// One second of a short motion. A test may stretch it.
    static let second = TestSwitch.force("SLOWPICTURES") ? 10.0 : 1.0
}
