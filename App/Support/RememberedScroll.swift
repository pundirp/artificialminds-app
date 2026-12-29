import SwiftUI

/// A tab's list comes back where it was left after a quit (blind C-21, C retest R2-C-06: Latest and Experiments came
/// back at their top while the tab and the gallery's row did return). The place is noted when a scroll comes to rest
/// and put back once, when the list first appears; nothing drives the scroll otherwise.
struct RememberedScroll: ViewModifier {
    var key: String
    @State private var position = ScrollPosition(edge: .top)
    @State private var offset: CGFloat = 0
    @State private var inset: CGFloat = 0
    @State private var restored = false
    @Environment(AppModel.self) private var model
    @State private var was: [CGFloat] = []
    @State private var window: [CGFloat] = []

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: [CGFloat].self, of: { [$0.contentOffset.y, $0.contentInsets.top, $0.containerSize.width, $0.containerSize.height, $0.contentSize.height, $0.bounds.height] }) { a, v in
                model.trace("S18 \(key) y \(Int(v[0])) inset \(Int(v[1])) win \(Int(v[2]))x\(Int(v[3])) len \(Int(v[4])) b \(Int(v[5]))")
            }
            .onScrollPhaseChange { a, b in model.trace("S18 \(key) phase \(a)>\(b)") }
            .onChange(of: position) { _, p in model.trace("S18 \(key) position point \(String(describing: p.point)) edge \(String(describing: p.edge)) id \(String(describing: p.viewID)) byUser \(p.isPositionedByUser)") }
            .onScrollGeometryChange(for: [CGFloat].self, of: { [$0.contentOffset.y, $0.contentInsets.top] }) { _, v in
                offset = v[0]; inset = v[1]
            }
            .onScrollPhaseChange { _, phase in
                guard phase == .idle, restored else { return }
                // At the top (within 20 points), nothing is noted: the list comes back at its top.
                LastPlace.save(offset + inset > 20 ? String(Double(offset)) : nil, key)
            }
            .onAppear {
                guard !restored else { return }
                if let y = LastPlace.read(key).flatMap(Double.init) {
                    // After the rows are laid out (the lists fill themselves on appear).
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        position.scrollTo(y: CGFloat(y))
                        restored = true
                    }
                } else { restored = true }
            }
    }
}

extension View {
    func remembersScroll(_ key: String) -> some View { modifier(RememberedScroll(key: key)) }
}
