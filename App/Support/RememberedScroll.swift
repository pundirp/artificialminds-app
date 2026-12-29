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
            .onScrollPhaseChange { _, phase in
                guard phase == .idle, restored else { return }
                // At the top (within 20 points), nothing is noted: the list comes back at its top.
                LastPlace.save(offset + inset > 20 ? String(Double(offset)) : nil, key)
            }
            .whenAtItsTop { if restored { LastPlace.save(nil, key) } }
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

/// Tells that a list has come to its top, also when no finger brought it there: a tap on the clock is the system's own way, and the scroll's
/// phase stays idle from its beginning to its end (as Home's NoteHomeTop found). What a list remembers of an older place must go then. Its
/// window and its length are as they were, and for half a second after either has changed nothing counts, so no turn and no new size is
/// taken for it. Its last points it goes slowly: from 20 points on it counts as there, as a place in a list does.
private struct AtItsTop: ViewModifier {
    var tell: () -> Void
    private struct Stand: Equatable { var y: CGFloat, window: CGSize, length: CGSize }
    /// A plain box: noting it draws nothing.
    private final class Rest { var laidOut = Date.distantFuture }
    @State private var rest = Rest()

    func body(content: Content) -> some View {
        content
            .onAppear { rest.laidOut = Date() }
            .onDisappear { rest.laidOut = .distantFuture }
            .onScrollGeometryChange(for: Stand.self, of: { Stand(y: $0.contentOffset.y + $0.contentInsets.top, window: $0.containerSize, length: $0.contentSize) }) { was, now in
                guard was.window == now.window, was.length == now.length else { rest.laidOut = Date(); return }
                if was.y > 20, now.y <= 20, Date().timeIntervalSince(rest.laidOut) > 0.5 { tell() }
            }
    }
}

extension View {
    func whenAtItsTop(_ tell: @escaping () -> Void) -> some View { modifier(AtItsTop(tell: tell)) }
}
