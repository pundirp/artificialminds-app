import SwiftUI
import UIKit

/// Room for the keyboard, taken from UIKit's own guide.
///
/// On an iPad that is turned after its keyboard was put away, SwiftUI goes on keeping the old keyboard's height free at
/// the bottom of every screen that opens next, until a keyboard comes up again: the lower part of Search and of the Menu
/// was grey (Duet's third walk, iOS 27.3). UIKit's keyboard guide is right all the time, so these screens leave
/// SwiftUI's room alone and take it from there.
private struct KeyboardRoom: ViewModifier {
    @State private var room: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .safeAreaPadding(.bottom, room)
            .background(KeyboardGuide { room = $0 }.accessibilityHidden(true))
            .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

extension View {
    func roomForKeyboard() -> some View { modifier(KeyboardRoom()) }
}

/// Says how much of the bottom of its own place the keyboard covers, at each change.
private struct KeyboardGuide: UIViewRepresentable {
    var covers: (CGFloat) -> Void

    func makeUIView(context: Context) -> Probe { Probe() }
    func updateUIView(_ probe: Probe, context: Context) { probe.covers = covers }

    final class Probe: UIView {
        var covers: ((CGFloat) -> Void)?
        private let edge = Edge()
        private var last: CGFloat = 0

        /// Stands at the keyboard's top edge, so that UIKit lays it out at each move of the keyboard.
        private final class Edge: UIView {
            var moved: (() -> Void)?
            override func layoutSubviews() { super.layoutSubviews(); moved?() }
        }

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            isAccessibilityElement = false
            keyboardLayoutGuide.usesBottomSafeArea = false
            edge.translatesAutoresizingMaskIntoConstraints = false
            edge.isUserInteractionEnabled = false
            addSubview(edge)
            NSLayoutConstraint.activate([
                edge.leadingAnchor.constraint(equalTo: leadingAnchor), edge.widthAnchor.constraint(equalToConstant: 1),
                edge.topAnchor.constraint(equalTo: topAnchor), edge.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor),
            ])
            edge.moved = { [weak self] in self?.tell() }
        }
        required init?(coder: NSCoder) { fatalError() }

        override func layoutSubviews() { super.layoutSubviews(); tell() }

        private func tell() {
            let now = max(0, bounds.height - keyboardLayoutGuide.layoutFrame.minY)
            guard window != nil, abs(now - last) > 0.5 else { return }
            last = now
            DispatchQueue.main.async { [weak self] in
                guard let self, self.last == now else { return }
                withAnimation(.easeOut(duration: 0.25)) { self.covers?(now) }
            }
        }
    }
}
#if DEBUG
extension View {
    @ViewBuilder func h13Room(_ name: String) -> some View {
        if KeyDiag.mode == "room" { roomForKeyboard().background(KeyDiagInset(name: name)) } else { background(KeyDiagInset(name: name)) }
    }
}
#endif
