import AMCore
import SwiftUI
import UIKit

/// The scroll view under a list and where its rows stand in it: for Home's ways to its top and to a card (`go`), and for the two moments in which a
/// list moves by itself although the reader has not touched it: the website's newer list comes in and puts a row over the ones in sight or takes one away, and a list that lay behind
/// another screen while the device turned there and back. SwiftUI keeps the distance from the list's top then, and other rows come into sight.
@MainActor
final class ListHandle {
    private weak var view: UIScrollView?
    /// At the top left of what holds the rows.
    private weak var corner: UIView?
    private var above: CGFloat { view.flatMap { corner?.convert(CGPoint.zero, to: $0).y } ?? 0 }
    /// The top of each row under that corner, as last laid out.
    private var rows: [String: CGFloat] = [:]
    /// Noted before the list changes: the row at the top of the screen that will still be there, and how far the list was scrolled past its top.
    private var held: (id: String, past: CGFloat)?
    /// Where the list stood as its place was noted, and then where it was last put. Elsewhere, something else has moved it since: a finger, or the
    /// app's own way to the top.
    private var stood: CGFloat = 0
    /// Where the list was at the last look (rest).
    private var seen: CGFloat?
    private var isStill = true
    /// The time in which a new layout may still come in. nil while the list is on no screen: it then begins as the list comes back.
    private var until: Date?

    private static let all = NSHashTable<ListHandle>.weakObjects()

    init() { Self.all.add(self) }

    /// Waits until no list on the screen moves: no finger is on one, none glides on, and none is on its way to its top after a tap on the tab or
    /// the clock. A newer list that went in then would stop it. A list that goes on moving by itself for four seconds is waited for no longer.
    static func rest() async {
        var looks = 0
        while looks < 40 {
            // While a finger has a list, and while it glides on, the main thread's loop is in a mode of its own.
            await withCheckedContinuation { c in RunLoop.main.perform(inModes: [.default]) { c.resume() } }
            for list in all.allObjects { list.look() }
            guard all.allObjects.contains(where: { $0.seen != nil }) else { return }
            try? await Task.sleep(for: .milliseconds(100))
            for list in all.allObjects { list.look() }
            if all.allObjects.allSatisfy(\.isStill) { return }
            if !all.allObjects.contains(where: { $0.view?.isTracking == true }) { looks += 1 }
        }
    }

    private func look() {
        let y = view?.window == nil ? nil : view?.contentOffset.y
        isStill = y == nil || (y == seen && view?.isTracking == false && view?.isDecelerating == false)
        seen = y
    }

    /// Every list notes its place, right before the website's newer list goes in. `rows`: what will still be there.
    static func holdAll(_ stays: Set<String>) { for list in all.allObjects { list.hold(stays) } }

    /// How far the list is scrolled past the top of this row.
    func past(_ id: String) -> CGFloat? {
        guard let view, let top = rows[id] else { return nil }
        return view.contentOffset.y - above - top
    }

    /// Scrolls the list so far past the top of this row, when it stands elsewhere.
    func stand(_ past: CGFloat, past id: String) {
        guard let view, let top = rows[id] else { return }
        let low = -view.adjustedContentInset.top, high = max(low, view.contentSize.height + view.adjustedContentInset.bottom - view.bounds.height)
        let y = min(high, max(low, above + top + past))
        if abs(view.contentOffset.y - y) > 0.5 { view.setContentOffset(CGPoint(x: view.contentOffset.x, y: y), animated: false) }
    }

    /// The list on its way to its top or to a row. At each picture of the screen its place follows from the time and from where the goal is then,
    /// whatever else goes on in the list. SwiftUI's own way (ScrollViewReader, and ScrollPosition as well) was lost now and then while a card opened
    /// or closed: 2 taps on the logo in 100 closed the card and left the list at its end (31 December 2026). So nothing on Home that moves goes
    /// SwiftUI's way any more: two ways at once pulled the list to and fro. A newer way takes the place of an older one. A finger on the list, a
    /// wheel and a scroll of the system's own end it. The logo is pressed over Home too, on a page that covers it whole: then the list is off the
    /// screen for a moment, and stands at its goal as soon as it is back. `there`: the list has come to its goal.
    func go(to goal: Goal, _ pace: Pace, after wait: Double = 0, there: @escaping () -> Void = {}) {
        way?.end()
        way = nil
        guard let view else { return }
        view.stopScrollingAndZooming()
        if pace == .atOnce, wait == 0 { put(view, to: goal, left: 0, from: 0); return there() }
        let begins = CACurrentMediaTime() + wait
        var from: CGFloat?, late = false
        way = Ticker(goal) { [weak self, weak view] now in
            guard let self, let view else { return false }
            guard view.window != nil else { late = true; return now < begins + 3 }
            if case .row(let id) = goal, self.rows[id] == nil { return false }       // it is no longer in the list
            let time = now - begins
            guard time >= 0 else { return true }
            guard !view.isTracking, !view.isDragging, !view.isDecelerating, !view.isScrollAnimating else { return false }
            if from == nil { from = view.contentOffset.y }
            let left = late ? 0 : pace.left(after: time), short = self.put(view, to: goal, left: left, from: from ?? 0)
            // A card low in the list: the list is not long enough before the card has all of its height.
            if left > 0 || (short && time < pace.lasts + 0.4) { return true }
            there()
            return false
        }
    }

    private var way: Ticker?

    /// A turn may replace the list before the final frame. Keep the destination as
    /// the saved place throughout the trip, but let an interrupted drag take over.
    var returningToTop: Bool { way?.returningToTop == true }

    /// So much of the way still to go, and no further than the list is long. Whether it is too short for the goal.
    @discardableResult
    private func put(_ view: UIScrollView, to goal: Goal, left: Double, from: CGFloat) -> Bool {
        let top = -view.adjustedContentInset.top, end = max(top, view.contentSize.height + view.adjustedContentInset.bottom - view.bounds.height)
        let aim = { if case .row(let id) = goal, let row = rows[id] { above + row } else { top } }()
        let y = min(end, max(top, aim + (from - aim) * left))
        if abs(view.contentOffset.y - y) > 0.05 { view.contentOffset.y = y }
        return aim > end + 0.5
    }

    enum Goal { case top, row(String) }

    enum Pace {
        /// Reduce Motion.
        case atOnce
        /// As a card on Home opens and closes.
        case withACard
        /// The system's usual one, as it was measured on 31 December 2026: 0.3 seconds, slow at both ends.
        case usual

        var lasts: Double { self == .atOnce ? 0 : self == .withACard ? HomeMotion.open : 0.3 }

        /// How much of the way is still to go, from 1 to 0.
        func left(after time: Double) -> Double {
            guard time < lasts else { return 0 }
            if self == .usual { return 1 - UnitCurve.easeInOut.value(at: time / lasts) }
            let c = HomeMotion.curve
            return 1 - UnitCurve.bezier(startControlPoint: UnitPoint(x: c.0, y: c.1), endControlPoint: UnitPoint(x: c.2, y: c.3)).value(at: time / lasts)
        }
    }

    /// Calls `step` for each picture of the screen until it says no.
    private final class Ticker: NSObject {
        private var link: CADisplayLink?
        private var step: ((CFTimeInterval) -> Bool)?

        private let goal: Goal
        var returningToTop: Bool {
            if case .top = goal { return step != nil }
            return false
        }

        init(_ goal: Goal, _ step: @escaping (CFTimeInterval) -> Bool) {
            self.goal = goal
            self.step = step
            super.init()
            link = CADisplayLink(target: self, selector: #selector(tick))
            link?.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
            link?.add(to: .main, forMode: .common)
        }
        @objc private func tick(_ link: CADisplayLink) { if step?(link.targetTimestamp) != true { end() } }
        func end() { link?.invalidate(); link = nil; step = nil }
    }

    private func hold(_ stays: Set<String>) {
        held = nil
        defer { rows = rows.filter { stays.contains($0.key) } }
        // At its top a list stays at its top, and shows what is new there. Over its first row it is at something of its own, such as Today's
        // picture.
        guard let view, isStill, view.contentOffset.y + view.adjustedContentInset.top > 20 else { return }
        let y = view.contentOffset.y - above, now = rows.sorted { $0.value < $1.value }
        guard let at = now.lastIndex(where: { $0.value <= y + 1 }) else { return }
        // One that goes away gives its place to the next under it, which stays where it stood.
        guard let row = now[at...].first(where: { stays.contains($0.key) }) ?? now[..<at].last(where: { stays.contains($0.key) }) else { return }
        held = (row.key, y - row.value)
        stood = view.contentOffset.y
        until = view.window == nil ? nil : Date().addingTimeInterval(1)
    }

    fileprivate func row(_ id: String, at y: CGFloat) {
        rows[id] = y
        guard let held, held.id == id, let view else { return }
        if until == nil { until = Date().addingTimeInterval(1) }
        // A finger has the list now, or the change is long over: then this is another change.
        guard let until, Date() < until, !view.isTracking, !view.isDragging, abs(view.contentOffset.y - stood) < 1 else { self.held = nil; return }
        stand(held.past, past: id)
        stood = view.contentOffset.y
        // The list hears of its new length after its rows have their places.
        DispatchQueue.main.async { [weak self] in
            guard let self, let held = self.held, held.id == id, let view = self.view, !view.isTracking, abs(view.contentOffset.y - self.stood) < 1 else { return }
            self.stand(held.past, past: id)
            self.stood = view.contentOffset.y
        }
    }

    fileprivate func found(_ list: UIScrollView?, by corner: UIView) {
        view = list
        self.corner = corner
        if list != nil, held != nil, until == nil { until = Date().addingTimeInterval(1) }
    }
}

extension EnvironmentValues {
    @Entry var listHandle: ListHandle?
}

extension View {
    /// On what stands inside the ScrollView.
    func knownTo(_ list: ListHandle) -> some View {
        environment(\.listHandle, list)
            .background(alignment: .topLeading) { ListFinder(list: list).frame(width: 1, height: 1).accessibilityHidden(true) }
            .coordinateSpace(.named(ListRow.space))
    }

    /// On a row of such a list. `id` is the piece's own.
    func listRow(_ id: String) -> some View { modifier(ListRow(id: id)) }
}

private struct ListRow: ViewModifier {
    static let space = "the rows of a list"
    @Environment(\.listHandle) private var list
    var id: String

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Self.space)).minY } action: { list?.row(id, at: $0) }
    }
}

/// An empty view in the list's content that finds the scroll view around it.
private struct ListFinder: UIViewRepresentable {
    var list: ListHandle

    func makeUIView(context: Context) -> Finder {
        let v = Finder()
        v.isUserInteractionEnabled = false
        v.isAccessibilityElement = false
        v.list = list
        return v
    }
    func updateUIView(_ v: Finder, context: Context) { v.list = list }

    final class Finder: UIView {
        weak var list: ListHandle?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            var up = superview
            while let v = up, !(v is UIScrollView) { up = v.superview }
            list?.found(up as? UIScrollView, by: self)
        }
    }
}
