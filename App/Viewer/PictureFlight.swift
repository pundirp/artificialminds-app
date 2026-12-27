import SwiftUI
import UIKit
import AMCore

/// A picture opens from its own thumbnail and goes back into it, as on the website (stillpoint/collection.html, "a picture
/// opens from its own thumbnail"): 0.3 s in and 0.26 s out, while the rest of the viewer fades. The viewer comes up over
/// the Gallery with no motion of the system's and moves a copy of the picture itself. With Reduce Motion it opens at once.
@MainActor @Observable
final class PictureFlight {
    static let shared = PictureFlight()
    /// The key of Today's picture. A picture of the collection has its own id.
    static let today = "today"

    struct Start: Equatable {
        var picture: String
        var key: String
        /// Nil where nothing moves: with Reduce Motion.
        var from: CGRect?
    }
    /// The thumbnail whose picture is away: its place stands empty.
    var away: String?
    /// The picture the viewer is about to go back to: the Gallery brings its row into sight.
    var landing: String?
    @ObservationIgnored private(set) var start: Start?
    @ObservationIgnored private var places: [String: Weak] = [:]
    private struct Weak { weak var view: UIView? }

    /// Opens the viewer from a thumbnail. Where the picture cannot be seen or is not drawn yet, it comes up as from anywhere else.
    func open(_ p: Picture, from key: String, drawn: Bool, _ present: () -> Void) {
        let from = drawn ? place(key) : nil
        start = Calm.on || from != nil ? Start(picture: p.id, key: key, from: Calm.on ? nil : from) : nil
        guard start != nil else { return present() }
        holdStill()
        present()
    }

    // MARK: The system's own slide

    @ObservationIgnored private var stillness: Task<Void, Never>?

    /// The system slides a screen up and down. Here it must come and go at once, since the picture moves by itself. The cover
    /// is presented from RootView a moment after the change that asks for it, so a transaction's `disablesAnimations` is lost
    /// on the way (seen on film, 24 December 2026). `moveAgain` ends it, and half a second does in any case.
    func holdStill() {
        UIView.setAnimationsEnabled(false)
        stillness?.cancel()
        stillness = Task {
            try? await Task.sleep(for: .milliseconds(500))
            if !Task.isCancelled { UIView.setAnimationsEnabled(true) }
        }
    }
    func moveAgain() {
        guard stillness != nil else { return }
        stillness?.cancel()
        stillness = nil
        UIView.setAnimationsEnabled(true)
    }

    func done() { start = nil; landing = nil; away = nil }

    /// A change that no animation around it takes along.
    static func still(_ change: () -> Void) {
        var t = Transaction(animation: nil)
        t.disablesAnimations = true
        withTransaction(t, change)
    }

    /// Where a thumbnail stands on the screen, when a reader can see it.
    func place(_ key: String) -> CGRect? {
        guard let v = places[key]?.view, let w = v.window, v.bounds.width > 1 else { return nil }
        let f = v.convert(v.bounds, to: nil), seen = f.intersection(w.bounds.inset(by: w.safeAreaInsets))
        return !seen.isNull && seen.width > 24 && seen.height > 24 ? f : nil
    }
    fileprivate func stands(_ key: String, _ view: UIView?, was: UIView) {
        if let view { places[key] = Weak(view: view) } else if places[key]?.view === was { places[key] = nil }
    }
}

/// Lies under a thumbnail and knows where it stands. It is asked at an opening and a closing alone, so a scroll costs nothing.
struct ThumbnailPlace: UIViewRepresentable {
    var key: String
    func makeUIView(context: Context) -> Spot { Spot() }
    func updateUIView(_ v: Spot, context: Context) { v.key = key }

    final class Spot: UIView {
        var key = "" {
            didSet {
                guard key != oldValue else { return }
                PictureFlight.shared.stands(oldValue, nil, was: self)
                if window != nil { PictureFlight.shared.stands(key, self, was: self) }
            }
        }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            isUserInteractionEnabled = false
            PictureFlight.shared.stands(key, window == nil ? nil : self, was: self)
        }
    }
}

/// The picture on its way between its thumbnail and the viewer.
struct FlyingPicture: View {
    struct Trip: Equatable {
        var picture: Picture
        var image: UIImage
        var rect: CGRect
        /// The model's name shows in the viewer alone, so it comes and goes on the way.
        var mark: Double
        static func == (a: Trip, b: Trip) -> Bool { a.picture.id == b.picture.id && a.image === b.image && a.rect == b.rect && a.mark == b.mark }
    }
    var state: Trip

    var body: some View {
        Image(uiImage: state.image).resizable()
            .frame(width: state.rect.width, height: state.rect.height)
            .overlay(alignment: .bottomTrailing) {
                if let maker = state.picture.maker, !maker.isEmpty {
                    MakerMark(text: maker, size: PictureStand.markSize, style: GalleryMarks.style(for: state.picture.id))
                        .padding(.trailing, 12).padding(.bottom, 10).opacity(state.mark)
                }
            }
            .accessibilityIgnoresInvertColors()
            .position(x: state.rect.midX, y: state.rect.midY)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Where the viewer's picture stands and how it is, for the way back. A plain box: noting it draws nothing.
@MainActor
final class ViewerPlace {
    /// The pages' box on the screen, and the bar with the close button: a picture scrolled up under it only fades.
    var pages: CGRect = .zero
    var bar: CGRect = .zero
    var zoomed = false
    /// The rule the pages are laid out by, nil on a phone held sideways.
    var room: ViewerRoom?

    /// Where a picture is drawn in the box: in its middle (PictureFace).
    func home(_ p: Picture) -> CGRect? {
        let box = pages.insetBy(dx: 12, dy: 0)
        guard box.width > 10, box.height > 10 else { return nil }
        let h = ViewerRoom.tall(p, in: box.size, room), w = h * p.aspect
        return CGRect(x: box.midX - w / 2, y: box.midY - h / 2, width: w, height: h)
    }
}
