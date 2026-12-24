import SwiftUI
import UIKit

/// Room for the keyboard on a screen where the reader types, taken from UIKit's own guide.
///
/// An iPad that is turned after its keyboard went away tells the app that a keyboard shows, with no height, at the foot
/// of the turned window. SwiftUI measures that against the height from before the turn, and from then on keeps a third of
/// every screen that opens free for a keyboard that is not there, until one comes up again: the lower part of Search and
/// of the Menu was grey (Duet's third walk; iOS 27.3). UIKit's keyboard guide is right all the while, so these screens
/// take their room from it and leave SwiftUI's alone. A screen with no field of its own only leaves SwiftUI's alone:
/// `.ignoresSafeArea(.keyboard)`.
private struct KeyboardRoom: ViewModifier {
    @State private var room: CGFloat = 0

    func body(content: Content) -> some View {
        // The reader of the size takes the place it is offered and no more, so that the guide under it measures that place
        // however tall the screen in it wants to be, and the screen's top never moves.
        GeometryReader { place in
            #if DEBUG
            let _ = H13.log("body place \(place.size) insets \(place.safeAreaInsets) room \(room)")
            #endif
            content.frame(width: place.size.width, height: max(0, place.size.height - room), alignment: .top)
        }
            .background(Theme.paper)
            .background { KeyboardGuide { room = $0 }.accessibilityHidden(true) }
            .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

extension View {
    /// The screen ends at the keyboard's top edge, on paper, and at its own foot when there is no keyboard.
    func roomForKeyboard() -> some View { modifier(KeyboardRoom()) }
}

/// Says how much of its own foot the keyboard covers, at each change.
private struct KeyboardGuide: UIViewRepresentable {
    var covers: (CGFloat) -> Void

    func makeUIView(context: Context) -> Probe { Probe() }
    func updateUIView(_ probe: Probe, context: Context) { probe.covers = covers }

    final class Probe: UIView {
        var covers: ((CGFloat) -> Void)?
        private let edge = Edge()
        private var last: CGFloat = 0

        /// Ends at the keyboard's top edge, so UIKit lays it out at each move of the keyboard.
        private final class Edge: UIView {
            var moved: (() -> Void)?
            override func layoutSubviews() { super.layoutSubviews(); moved?() }
        }

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            keyboardLayoutGuide.usesBottomSafeArea = false
            edge.translatesAutoresizingMaskIntoConstraints = false
            addSubview(edge)
            NSLayoutConstraint.activate([
                edge.leadingAnchor.constraint(equalTo: leadingAnchor),
                edge.widthAnchor.constraint(equalToConstant: 1),
                edge.topAnchor.constraint(equalTo: topAnchor),
                edge.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor),
            ])
            edge.moved = { [weak self] in self?.tell() }
        }
        required init?(coder: NSCoder) { fatalError("made in code alone") }

        override func layoutSubviews() { super.layoutSubviews(); tell() }

        private func tell() {
            guard window != nil else { return }
            let now = max(0, bounds.height - keyboardLayoutGuide.layoutFrame.minY)
            #if DEBUG
            H13.log("tell bounds \(bounds) in window \(convert(bounds, to: nil)) guide \(keyboardLayoutGuide.layoutFrame) edge \(edge.frame) now \(now) last \(last)")
            #endif
            guard abs(now - last) > 0.5 else { return }
            last = now
            // After this pass of the layout: a change of state inside it would be lost.
            DispatchQueue.main.async { [weak self] in
                guard let self, self.last == now else { return }
                withAnimation(.easeOut(duration: 0.25)) { self.covers?(now) }
            }
        }
    }
}

#if DEBUG
enum H13 {
    static func log(_ s: String) {
        guard let p = ProcessInfo.processInfo.environment["AM_H13_LOG"] else { return }
        let line = "H13 \(String(format: "%.2f", CACurrentMediaTime())) \(s)\n"
        if let h = FileHandle(forWritingAtPath: p) { h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close() }
        else { try? Data(line.utf8).write(to: URL(fileURLWithPath: p)) }
    }
}
#endif
