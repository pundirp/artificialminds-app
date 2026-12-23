import SwiftUI

/// The way to the top of the open article for anything outside the reader, such as a row in the menu.
@MainActor
enum ReaderTop {
    private static var open: (owner: UUID, go: () -> Void)?

    /// An article is open.
    static var isOpen: Bool { open != nil }

    /// Scrolls the open article to its top and shows the bar. Nothing without an open article. A menu or a sheet over the
    /// article closes first.
    static func scroll() { open?.go() }

    static func opened(_ owner: UUID, go: @escaping () -> Void) { open = (owner, go) }
    static func closed(_ owner: UUID) { if open?.owner == owner { open = nil } }
}

/// Behind the iPad's Contents column, which stands under the clock: its list does not take the tap on the clock, so the tap
/// goes to the article beside it, whether the column is open or closed.
struct ClockLeavesTheListAlone: UIViewRepresentable {
    func makeUIView(context: Context) -> Finder {
        let v = Finder()
        v.isUserInteractionEnabled = false
        return v
    }
    func updateUIView(_ v: Finder, context: Context) {}

    final class Finder: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            // Once the column is laid out, and again after it has slid in.
            for wait in [0.05, 0.6] {
                DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in self?.quiet() }
            }
        }

        private func quiet() {
            guard let window else { return }
            let mine = convert(bounds, to: nil).insetBy(dx: -1, dy: -1)
            func walk(_ v: UIView) {
                if let list = v as? UIScrollView, mine.contains(CGPoint(x: list.convert(list.bounds, to: nil).midX, y: mine.midY)),
                   list.convert(list.bounds, to: nil).width <= mine.width { list.scrollsToTop = false }
                v.subviews.forEach(walk)
            }
            walk(window)
        }
    }
}
