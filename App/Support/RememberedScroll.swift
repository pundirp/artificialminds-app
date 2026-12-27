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

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: [CGFloat].self, of: { [$0.contentOffset.y, $0.contentInsets.top] }) { _, v in
                offset = v[0]; inset = v[1]
            }
            .modifier(HomeDiagWatch(name: "tab"))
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
