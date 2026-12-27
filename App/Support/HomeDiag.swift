import SwiftUI
import UIKit

/// Scratch, never merge: what a list tells as it moves, by whatever way.
@MainActor enum HomeDiag {
    private static let zero = CACurrentMediaTime()
    private static var lines: [String] = []
    static weak var label: UIView?
    static func add(_ s: String) {
        lines.append("\(Int((CACurrentMediaTime() - zero) * 1000)) \(s)")
        if lines.count > 80 { lines.removeFirst(lines.count - 80) }
        label?.accessibilityLabel = String(lines.joined(separator: "\n").suffix(1900))
    }
    static func clear() { lines = []; label?.accessibilityLabel = "" }

    /// The lists on the screen that can scroll up and down, from left to right.
    static var lists: [UIScrollView] {
        var out: [UIScrollView] = []
        func walk(_ v: UIView) {
            if v.isHidden || v.alpha == 0 { return }
            if let s = v as? UIScrollView, s.bounds.height > 200, s.contentSize.height > s.bounds.height - s.adjustedContentInset.top - s.adjustedContentInset.bottom { out.append(s) }
            v.subviews.forEach(walk)
        }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes { scene.windows.forEach(walk) }
        return out.sorted { $0.convert($0.bounds, to: nil).minX < $1.convert($1.bounds, to: nil).minX }
    }
    /// t: a finger on it, d: dragged, g: glides, a: an animation moves it, and its offset.
    static var flags: String {
        lists.prefix(2).map { s in
            (s.isTracking ? "t" : "") + (s.isDragging ? "d" : "") + (s.isDecelerating ? "g" : "") + (s.isScrollAnimating ? "a" : "") + "@\(Int(s.contentOffset.y + s.adjustedContentInset.top))"
        }.joined(separator: " ")
    }
    static func voiceOver(_ way: UIAccessibilityScrollDirection) {
        guard let s = lists.first else { return add("no list") }
        add("voiceover scroll asked \(flags)")
        // Up: at once, as a jump. Down: with UIKit's own animation. Neither has a finger.
        let y = s.contentOffset.y + (way == .up ? -200 : 260)
        s.setContentOffset(CGPoint(x: s.contentOffset.x, y: max(-s.adjustedContentInset.top, y)), animated: way == .down)
        add("moved with no finger \(flags)")
    }
}

struct HomeDiagLabel: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let l = UIView()
        l.isAccessibilityElement = true
        l.accessibilityIdentifier = "home-diag"
        l.accessibilityTraits = .staticText
        HomeDiag.label = l
        return l
    }
    func updateUIView(_ v: UIView, context: Context) {}
}

struct HomeDiagButtons: View {
    var body: some View {
        HStack(spacing: 0) {
            HomeDiagLabel().frame(width: 4, height: 30)
            Button("clear") { HomeDiag.clear() }.accessibilityIdentifier("diag-clear").frame(width: 34, height: 30)
            Button("up") { HomeDiag.voiceOver(.up) }.accessibilityIdentifier("diag-up").frame(width: 34, height: 30)
            Button("dn") { HomeDiag.voiceOver(.down) }.accessibilityIdentifier("diag-down").frame(width: 34, height: 30)
        }
        .font(.system(size: 10)).background(Color.yellow)
    }
}

struct HomeDiagGeo: Equatable { var y: CGFloat; var box: CGFloat; var content: CGFloat }

struct HomeDiagWatch: ViewModifier {
    var name: String
    @State private var told: HomeDiagGeo?
    func body(content: Content) -> some View {
        content
            .onAppear { HomeDiag.add("\(name) appears") }
            .onDisappear { HomeDiag.add("\(name) disappears") }
            .onScrollPhaseChange { a, b in HomeDiag.add("\(name) phase \(a) to \(b) \(HomeDiag.flags)") }
            .onScrollGeometryChange(for: HomeDiagGeo.self, of: { HomeDiagGeo(y: $0.contentOffset.y + $0.contentInsets.top, box: $0.containerSize.height, content: $0.contentSize.height) }) { a, b in
                // Every change of a size, and of the offset the first, the large ones and the arrival at the top.
                let sizes = a.box != b.box || a.content != b.content
                guard sizes || told == nil || abs(b.y - (told?.y ?? 0)) > 150 || (b.y <= 0.5 && a.y > 0.5) else { return }
                told = b
                HomeDiag.add("\(name) y \(Int(a.y))>\(Int(b.y))\(sizes ? " box \(Int(a.box))>\(Int(b.box)) content \(Int(a.content))>\(Int(b.content))" : "") \(HomeDiag.flags)")
            }
    }
}
