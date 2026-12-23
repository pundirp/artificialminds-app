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

/// Behind the iPad's Contents column, which stands under the clock. UIKit gives a tap on the clock to a list that stands
/// under it, so with the column open the article never heard of it. This empty scroll view answers in the place of the
/// column's own list, and the tap goes to the article as it does with the column closed.
struct ColumnClock: UIViewRepresentable {
    var tapped: () -> Void
    var trace: (String) -> Void

    func makeUIView(context: Context) -> Ear {
        let v = Ear()
        v.delegate = v
        v.scrollsToTop = true
        v.showsVerticalScrollIndicator = false
        v.contentInsetAdjustmentBehavior = .never
        v.accessibilityElementsHidden = true
        return v
    }
    func updateUIView(_ v: Ear, context: Context) { v.tapped = tapped; v.trace = trace }

    final class Ear: UIScrollView, UIScrollViewDelegate {
        var tapped: () -> Void = {}
        var trace: (String) -> Void = { _ in }

        override func layoutSubviews() {
            super.layoutSubviews()
            // Never at its own top: UIKit asks only a list that has somewhere to go.
            let size = CGSize(width: bounds.width, height: bounds.height + 200)
            if contentSize != size { contentSize = size }
            if contentOffset.y != 100 { contentOffset.y = 100 }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            // Once the column is laid out, and again after it has slid in.
            for wait in [0.05, 0.6] {
                DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in self?.quietTheList() }
            }
        }

        private func quietTheList() {
            guard let window else { return }
            let mine = convert(bounds, to: nil).insetBy(dx: -1, dy: -1)
            var found = 0
            func walk(_ v: UIView) {
                if v !== self, let list = v as? UIScrollView {
                    let r = list.convert(list.bounds, to: nil)
                    if r.minX >= mine.minX && r.maxX <= mine.maxX { list.scrollsToTop = false; found += 1 }
                }
                v.subviews.forEach(walk)
            }
            walk(window)
            trace("clock: the column's lists \(found)")
        }

        func scrollViewShouldScrollToTop(_ scrollView: UIScrollView) -> Bool {
            trace("clock tapped over the column")
            tapped()
            return false
        }
    }
}
