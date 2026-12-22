import SwiftUI
import UIKit
import Photos
import AMCore

/// The picture viewer, as the mock has it: the picture is the focus, on white, with the model's name drawn on it
/// as the website's viewer does. The name of the picture, the "i" for its note and the dots for its options sit
/// under it, never on it; then the arrows to the pictures either side and "1 of 99" with the line that shows where
/// this picture is in the collection. Close at the top right.
///
/// The owner's rules, kept by the layout itself (fix-shell, 11 December 2026):
/// - Nothing moves because a panel opens: the picture's box and the controls' box have fixed heights worked out from
///   the window alone. "About this picture" opens between the arrows, over the place line, so the picture neither moves
///   nor shrinks (blind B-06, C-12) and the arrows and the count stay where they are (blind list B25).
/// - Controls never sit on the picture, and their column is as wide as the picture (B-09).
/// - Pinch and double tap zoom inside the picture's own box, which clips it (B-08); pull down closes; the arrow keys
///   go to the pictures either side and Escape closes (B-07, B-19).
/// - On a phone held sideways, the controls stand in a column beside the picture.
struct PictureViewer: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    var startID: String
    @State private var current: String

    init(startID: String) {
        self.startID = startID
        _current = State(initialValue: startID)   // the first frame shows the chosen picture, not picture 1 (S-22)
    }
    @State private var showNote = false
    /// The share sheet asked for from the More menu.
    @State private var shareTarget: ShareTarget?
    /// A short line in place of "1 of 99" for a moment: "Saved to Photos", "Link copied".
    @State private var status: String?
    @State private var statusTask: Task<Void, Never>?
    @State private var deniedAlert = false
    @State private var restricted = false
    @State private var againPicture: Picture?
    /// Pictures being saved now.
    @State private var saving = Set<String>()

    static let topBar: CGFloat = 56
    static let titleRow: CGFloat = 56
    /// The arrows (56), the place line and its count (about 36) and a margin: also the note's space.
    static let lower: CGFloat = 112
    /// Kept clear at each side of the open note: the arrows, with the count under the left one.
    private var noteSide: CGFloat { typeSize >= .xLarge ? 90 : 76 }
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The tallest picture that sets the room left for a longer note (see `noteRoom`).
    static let tallAspect: CGFloat = 0.72

    /// Height the picture cannot use in this window, given to the note, up to 56 points. Worked out from the window
    /// alone, so it is the same with the note open or closed.
    private static func noteRoom(_ size: CGSize) -> CGFloat {
        let left = size.height - topBar - titleRow - lower - (size.width - 48) / tallAspect
        return min(56, max(0, left.rounded(.down)))
    }
    /// The title row's two buttons, "About this picture" and More, 44 points each with a gap between.
    static let buttonGap: CGFloat = 8
    static let buttonsWidth: CGFloat = 44 + buttonGap + 44

    var body: some View {
        let pictures = model.index?.pictures.filter { $0.retired == nil } ?? []
        let i = pictures.firstIndex { $0.id == current } ?? 0
        GeometryReader { g in
            let size = g.size
            let sideways = size.width > size.height && size.height < 600
            if sideways {
                HStack(spacing: 0) {
                    pages(pictures)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    VStack(spacing: 0) {
                        closeBar.frame(height: Self.topBar)
                        Spacer(minLength: 0)
                        if pictures.indices.contains(i) {
                            controls(pictures, i, lower: Self.lower + min(56, max(0, size.height - Self.topBar - Self.titleRow - 44 - Self.lower)), stacked: true)
                        }
                    }
                    .frame(width: min(320, size.width * 0.38))
                    .padding(.trailing, 8)
                }
            } else {
                let lower = Self.lower + Self.noteRoom(size)
                let picH = max(120, size.height - Self.topBar - Self.titleRow - lower)
                let room = max(100, size.width - 24)
                // The controls' column: as wide as the widest picture at this size, and never narrower than a
                // comfortable line. One width for every picture, so the arrows and the buttons stay in one place as the
                // reader moves from picture to picture (build 9, item 12: they moved with each picture's width on an
                // iPad). On an iPhone it is the full width less the margins, as before.
                let widest = CGFloat(pictures.map(\.aspect).filter { $0 > 0 }.max() ?? 1)
                let shownWidth = min(room, picH * widest)
                let column = min(room, max(shownWidth, min(room, 560)))
                VStack(spacing: 0) {
                    closeBar.frame(height: Self.topBar)
                    pages(pictures).frame(height: picH)
                    if pictures.indices.contains(i) {
                        controls(pictures, i, lower: lower).frame(width: column)
                    }
                    Spacer(minLength: 0)
                }
                .frame(width: size.width, height: size.height)
            }
        }
        // Nothing moves because a keyboard shows (blind C retest R2-C-01): the window's size alone sets the boxes.
        .ignoresSafeArea(.keyboard)
        .background(Theme.paper.ignoresSafeArea())
        .onKeyPress(.escape) { dismiss(); return .handled }
        .accessibilityAction(.escape) { dismiss() }   // VoiceOver's two-finger scrub closes the viewer (S-20)
        // Escape and the arrow keys, with the note open or not (B-07, S-21), through a UIKit key catcher.
        .background {
            KeyCatcher(escape: { dismiss() },
                       left: { if i > 0 { withAnimation { current = pictures[i - 1].id } } },
                       right: { if i + 1 < pictures.count { withAnimation { current = pictures[i + 1].id } } })
                .frame(width: 1, height: 1).accessibilityHidden(true)
        }
        .onAppear {
            if current.isEmpty { current = startID }
            // The saved screen already names the newly opened picture. Only a swipe
            // or arrow in this viewer should override it or move the grid on Close.
            if LastPlace.read(LastPlace.galleryPicture) != current {
                LastPlace.save(nil, LastPlace.galleryPicture)
            }
        }
        .alert(Words.photosNotAllowed, isPresented: $deniedAlert) {
            // Screen Time's restriction cannot be changed in the app's settings: no Settings button then (S-32).
            #if !AM_ISOLATED_REGRESSION
            if !restricted {
                Button(Words.settings) { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } }
            }
            #endif
            Button(Words.cancel, role: .cancel) {}
        }
        .alert(Words.alreadySaved, isPresented: Binding(get: { againPicture != nil }, set: { if !$0 { againPicture = nil } }),
               presenting: againPicture) { p in
            Button(Words.saveAgain) { store(p) }
            Button(Words.cancel, role: .cancel) {}
        }
    }

    private var closeBar: some View {
        HStack {
            Spacer()
            Button { dismiss() } label: {
                InkIcon("am-close", size: 28).foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .accessibilityLabel(Words.close)
            .accessibilityIdentifier("viewer-close")
            .keyboardShortcut(.cancelAction)     // Escape (B-07, B-19)
        }
        .padding(.horizontal, 12)
    }

    private func pages(_ pictures: [Picture]) -> some View {
        TabView(selection: $current) {
            ForEach(pictures) { p in
                ZoomablePicture(picture: p, isCurrent: p.id == current, onPullDown: { dismiss() }).tag(p.id)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .onChange(of: current) { _, id in
            showNote = false
            // The gallery comes back at this picture's row, after the viewer closes or after a quit (C-21).
            LastPlace.save(id, LastPlace.galleryPicture)
        }
    }

    /// The picture's note, or nil when it has no words: 19 of the 99 pictures carry an empty note, and their "About
    /// this picture" opened an empty space (ShellTests.testB06NoteOnlyWhereThereIsOne).
    static func noteText(_ p: Picture) -> String? {
        guard let n = p.note, !n.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return n
    }

    /// The title row, then the space below it that holds the arrows, the place line and the note. `stacked`: the
    /// narrow column beside the picture on a phone held sideways, where the title has a row of its own and the two
    /// buttons stand under it at the right.
    private func controls(_ pictures: [Picture], _ i: Int, lower: CGFloat, stacked: Bool = false) -> some View {
        let p = pictures[i]
        return VStack(spacing: 0) {
            if stacked {
                titleText(p).frame(maxWidth: .infinity).frame(height: Self.titleRow)
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    titleButtons(p)
                }
                .frame(height: 44)
            } else {
                // The title stands on the column's centre line, which is the screen's: an empty box on its left as wide
                // as the two buttons on its right (build 9, item 12; the website's collection page centres the name
                // between equal spacers the same way).
                HStack(alignment: .center, spacing: 8) {
                    Color.clear.frame(width: Self.buttonsWidth, height: 44).accessibilityHidden(true)
                    titleText(p).frame(maxWidth: .infinity)
                    titleButtons(p)
                }
                .frame(height: Self.titleRow)
            }

            let note = showNote ? Self.noteText(p) : nil
            ZStack(alignment: .top) {
                VStack(spacing: 0) {
                    HStack {
                        arrow(to: i > 0 ? pictures[i - 1] : nil, number: i, icon: "am-back", key: .leftArrow)
                        Spacer()
                        arrow(to: i + 1 < pictures.count ? pictures[i + 1] : nil, number: i + 2, icon: "am-next", key: .rightArrow)
                    }
                    .frame(height: 56)
                    Place(index: i, count: pictures.count, status: status, lineShown: note == nil)
                        .padding(.horizontal, 6)
                }
                if let note {
                    ScrollView {
                        Text(note).font(Theme.serif(16)).lineSpacing(4).foregroundStyle(Theme.inkSoft)
                            .frame(maxWidth: 640, alignment: .leading)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 4)
                            .padding(.bottom, 8)
                            .accessibilityIdentifier("viewer-note")
                    }
                    .scrollIndicatorsFlash(onAppear: true)   // a long note says that it goes on
                    .padding(.horizontal, noteSide)
                    // "Link copied" and the like are wider than the count: the note ends above them for that moment.
                    .frame(height: status == nil ? lower : 72)
                    .transition(.opacity)
                }
            }
            .frame(height: lower, alignment: .top)
            .clipped()
        }
        // The viewer's words follow the text size up to XXL and stop there: its boxes are fixed so the picture never
        // moves, and at the accessibility sizes the title was cut, the numbers crowded the place line and the note ran
        // into the arrows (blind A30). The note scrolls in its space; the title takes two lines and then shrinks a little.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func titleText(_ p: Picture) -> some View {
        Text("\u{201C}\(p.title)\u{201D}")
            .font(Theme.serif(20, relativeTo: .title3).italic())
            .foregroundStyle(Theme.inkSoft)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .accessibilityIdentifier("viewer-title")
    }

    /// "About this picture" and More, in fixed places. A picture with no note keeps an empty place where its "About
    /// this picture" would be, so More never moves from picture to picture (build 9, item 12).
    private func titleButtons(_ p: Picture) -> some View {
        HStack(spacing: Self.buttonGap) {
            if Self.noteText(p) != nil {
                Button { withAnimation(.easeOut(duration: 0.2)) { showNote.toggle() } } label: {
                    InkIcon("am-about", size: 18).foregroundStyle(Theme.grey)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel(Text("About this picture"))   // Draft words: for the owner's approval.
                .accessibilityIdentifier("viewer-about")
            } else {
                Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
            }
            Menu {
                if let link = p.url {
                    // The system's share sheet, presented by UIKit from the More button (a popover there on an
                    // iPad): the address alone is what is shared (Copy gives the link), and the header names the
                    // picture with the artist's name as its second line, the one place besides the picture where the
                    // owner lets that name stand (C retest R2-C-08). Not a ShareLink: inside the menu it presented
                    // while the menu was closing, and on the iPad mini nothing came (B retest R2-B-02).
                    Button {
                        var t = ShareTarget.make(model, url: link, title: p.title, picture: p.smallFile)
                        t.heading = p.maker.map { "\(p.title)\n\($0)" } ?? p.title
                        model.trace("share asked at \(ShareAnchor.clock()) ms")
                        shareTarget = t
                    } label: { InkLabel(title: Words.share, icon: "am-share") }
                    #if AM_ISOLATED_REGRESSION
                    Button {} label: { InkLabel(title: Words.copyLink, icon: "am-copy-link") }.disabled(true)
                    #else
                    Button { UIPasteboard.general.url = link; flash(Words.linkCopied) } label: {
                        InkLabel(title: Words.copyLink, icon: "am-copy-link")
                    }
                    #endif
                }
                Button { save(p) } label: { InkLabel(title: "Save to Photos", icon: "am-download") }   // Draft words.
            } label: {
                InkIcon("am-menu", size: 22).foregroundStyle(Theme.inkSoft)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .background { ShareAnchor(target: $shareTarget).accessibilityHidden(true) }
            .accessibilityLabel(Text("More"))
        }
        .frame(width: Self.buttonsWidth)
    }

    @ViewBuilder
    private func arrow(to p: Picture?, number: Int, icon: String, key: KeyEquivalent) -> some View {
        if let p {
            Button { withAnimation { current = p.id } } label: {
                VStack(spacing: 5) {
                    InkIcon(icon, size: 26)
                    Text("\(number)").font(Theme.serif(15))
                }
                .foregroundStyle(Theme.ink)
                .frame(width: 52, height: 52)
                .contentShape(Rectangle())
            }
            .keyboardShortcut(key, modifiers: [])
            .accessibilityLabel(Text("Picture \(number)"))
        } else {
            Color.clear.frame(width: 52, height: 52)
        }
    }

    private func flash(_ text: String) {
        statusTask?.cancel()
        status = text
        UIAccessibility.post(notification: .announcement, argument: text)
        statusTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { status = nil }
        }
    }

    /// Save to Photos (blind C-11): a picture saved before asks first, so a second tap does not add a copy unasked.
    #if AM_ISOLATED_REGRESSION
    private func save(_ p: Picture) {}
    private func store(_ p: Picture) {}
    #else
    private func save(_ p: Picture) {
        guard !saving.contains(p.id) else { return }   // a second tap while the first save runs adds nothing (S-07)
        if SavedPictures.contains(p.id) { againPicture = p } else { store(p) }
    }

    private func store(_ p: Picture) {
        guard !saving.contains(p.id) else { return }
        saving.insert(p.id)
        Task { @MainActor in
            defer { saving.remove(p.id) }
            // Add-only: asks for NSPhotoLibraryAddUsageDescription, never for reading the library.
            let auth = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard auth == .authorized || auth == .limited else { restricted = auth == .restricted; deniedAlert = true; return }
            guard let fetcher = model.fetcher else { return }
            // The picture as published, never the gallery's small copy: with no connection, the app's line for it.
            let data: Data
            do {
                data = try await fetcher.file(p.file, expected: model.listedHash(p.file)).data
            } catch {
                var reason = PictureLoadFailure.connection
                reason.record(error)
                flash(reason.message(fallback: Words.needsConnection))
                return
            }
            guard UIImage(data: data) != nil else { flash(Words.didNotLoad); return }
            do {
                // The file as published, not a re-encoded copy.
                try await PHPhotoLibrary.shared().performChanges {
                    PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
                }
                SavedPictures.add(p.id)
                flash(Words.savedToPhotos)
            } catch {
                flash(Words.notSaved)
            }
        }
    }
    #endif
}

/// The pictures saved to Photos from this app, by id, so a second save asks first.
enum SavedPictures {
    private static let key = "savedToPhotos"
    static func contains(_ id: String) -> Bool { (UserDefaults.standard.stringArray(forKey: key) ?? []).contains(id) }
    static func add(_ id: String) {
        var all = UserDefaults.standard.stringArray(forKey: key) ?? []
        if !all.contains(id) { all.append(id) }
        UserDefaults.standard.set(all, forKey: key)
    }
}

/// "1 of 99" and the line with the mark where this picture is (the mock's slider, shown, not dragged yet). A status
/// ("Saved to Photos") stands in place of the count for a moment, so nothing moves to make room for it.
private struct Place: View {
    var index: Int
    var count: Int
    var status: String?
    /// The line makes way for an open note; its place is kept, so the count does not move.
    var lineShown = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { g in
                let x = count > 1 ? g.size.width * CGFloat(index) / CGFloat(count - 1) : 0
                ZStack(alignment: .leading) {
                    Rectangle().fill(Theme.hair).frame(height: 1).offset(y: 3)
                    InkIcon("am-position-marker", size: 12).foregroundStyle(Theme.ink)
                        .offset(x: x - 6, y: -3)
                }
            }
            .frame(height: 10)
            .opacity(lineShown ? 1 : 0)
            .accessibilityHidden(true)
            ZStack(alignment: .leading) {
                HStack(spacing: 0) {
                    Text("\(index + 1)").font(Theme.serif(15)).foregroundStyle(Theme.red)
                    Text(" of \(count)").font(Theme.serif(15).lowercaseSmallCaps()).foregroundStyle(Theme.grey)
                }
                .accessibilityElement(children: .combine)
                .opacity(status == nil ? 1 : 0)
                if let status {
                    Text(status).font(Theme.serif(15)).foregroundStyle(Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .accessibilityIdentifier("viewer-status")
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.2), value: status)
        }
    }
}

/// One picture in its own box, zoomable inside it.
struct ZoomablePicture: View {
    @Environment(AppModel.self) private var model
    var picture: Picture
    var isCurrent: Bool
    var onPullDown: () -> Void

    var body: some View {
        ZoomHost(content: AnyView(PictureFace(picture: picture).environment(model)), isCurrent: isCurrent, onPullDown: onPullDown)
            .padding(.horizontal, 12)
            .accessibilityElement(children: .contain)
    }
}

/// The picture with the model's name drawn in its corner. Offline, the gallery's small copy (kept on the device)
/// stands in for the large one; with neither, the app's line for it, not an empty box (blind C-06).
private struct PictureFace: View {
    var picture: Picture
    var body: some View {
        StoredImage(url: picture.file(atLeast: 1200), tint: Color(css: picture.colour)?.opacity(0.12) ?? Theme.tint,
                    contentMode: .fit, alt: picture.title, fallback: picture.file, moreFallbacks: [picture.smallFile],
                    failedText: Words.needsConnection, standIn: picture.smallFile)
            .aspectRatio(picture.aspect, contentMode: .fit)
            .overlay(alignment: .bottomTrailing) {
                if let maker = picture.maker, !maker.isEmpty {
                    MakerMark(text: maker, size: 10.5, style: GalleryMarks.style(for: picture.id)).padding(.trailing, 12).padding(.bottom, 10)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The picture and the model's name drawn on it keep their colours under Smart Invert (hunt app-review-5).
            .accessibilityIgnoresInvertColors()
            .accessibilityElement()
            .accessibilityLabel(picture.title)
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier("viewer-picture-\(picture.id)")
    }
}

/// A UIScrollView that zooms the picture inside its own box (pinch, double tap), and a pull down that closes the viewer
/// while the picture is not zoomed. The box clips the zoomed picture, so it never spills over the controls.
struct ZoomHost: UIViewRepresentable {
    var content: AnyView
    var isCurrent: Bool
    var onPullDown: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> ZoomScrollView {
        let sv = ZoomScrollView()
        sv.minimumZoomScale = 1
        sv.maximumZoomScale = 4
        sv.showsHorizontalScrollIndicator = false
        sv.showsVerticalScrollIndicator = false
        sv.bouncesZoom = true
        sv.clipsToBounds = true
        sv.backgroundColor = .clear
        sv.contentInsetAdjustmentBehavior = .never
        sv.accessibilityIgnoresInvertColors = true     // the zoomed picture too, under Smart Invert (app-review-5)
        sv.delegate = context.coordinator
        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = .clear
        host.safeAreaRegions = []
        sv.addSubview(host.view)
        sv.content = host.view
        context.coordinator.host = host
        context.coordinator.scrollView = sv

        let double = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.doubleTap(_:)))
        double.numberOfTapsRequired = 2
        // Recognised together with any other gesture on the way (the page view's, SwiftUI's own in the picture), so
        // none of them can swallow the second tap (blind R2-a-06, B-08 in the B retest: double tap did not zoom).
        double.delegate = context.coordinator
        sv.addGestureRecognizer(double)
        context.coordinator.doubleRecognizer = double

        let pull = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pull(_:)))
        pull.delegate = context.coordinator
        // One finger only: two fingers are a pinch, never a pull, even when their middle moves down.
        pull.maximumNumberOfTouches = 1
        sv.addGestureRecognizer(pull)
        // The scroll view's own pan waits for the pull to fail (it fails at once unless the drag is downward with the
        // picture whole), so a pull down is not taken by it (fix-shell CI run 48906633311: the pull did nothing).
        sv.panGestureRecognizer.require(toFail: pull)
        context.coordinator.pullRecognizer = pull
        return sv
    }

    func updateUIView(_ sv: ZoomScrollView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.host?.rootView = content
        // A picture swiped away goes back to its whole view.
        if !isCurrent, sv.zoomScale > 1.001 { sv.setZoomScale(1, animated: false) }
    }

    @MainActor
    final class Coordinator: NSObject, UIScrollViewDelegate, UIGestureRecognizerDelegate {
        var parent: ZoomHost
        var host: UIHostingController<AnyView>?
        weak var scrollView: ZoomScrollView?
        weak var pullRecognizer: UIPanGestureRecognizer?
        weak var doubleRecognizer: UITapGestureRecognizer?

        init(_ parent: ZoomHost) { self.parent = parent }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { host?.view }

        /// A pinch owns the fingers from its start: the pages around the picture let go of them (see ZoomScrollView).
        func scrollViewWillBeginZooming(_ sv: UIScrollView, with view: UIView?) {
            guard let pinch = sv.pinchGestureRecognizer, [.began, .changed].contains(pinch.state), !TestSwitch.old("B24") else { return }
            var up = sv.superview
            while let v = up {
                if let pages = v as? UIScrollView, pages.panGestureRecognizer.isEnabled {
                    pages.panGestureRecognizer.isEnabled = false   // off and on again ends a drag under way
                    pages.panGestureRecognizer.isEnabled = true
                }
                up = v.superview
            }
        }

        /// Back at the whole picture: exactly the box again.
        func scrollViewDidEndZooming(_ sv: UIScrollView, with view: UIView?, atScale scale: CGFloat) {
            // Pinched back almost to the whole picture: the rest of the way, so it is never left a little enlarged, where
            // a pull down does not close it (blind list B24).
            if scale > sv.minimumZoomScale + 0.001, scale < 1.12 { sv.setZoomScale(sv.minimumZoomScale, animated: true); return }
            guard scale <= sv.minimumZoomScale + 0.001, let v = view else { return }
            v.center = CGPoint(x: sv.bounds.width / 2, y: sv.bounds.height / 2)
            sv.contentSize = sv.bounds.size
            sv.contentOffset = .zero
        }

        @objc func doubleTap(_ r: UITapGestureRecognizer) {
            guard let sv = scrollView, let v = host?.view else { return }
            if sv.zoomScale > 1.01 {
                sv.setZoomScale(1, animated: true)
            } else {
                let p = r.location(in: v)
                let s: CGFloat = 2.5
                let w = sv.bounds.width / s, h = sv.bounds.height / s
                sv.zoom(to: CGRect(x: p.x - w / 2, y: p.y - h / 2, width: w, height: h), animated: true)
            }
        }

        @objc func pull(_ g: UIPanGestureRecognizer) {
            guard let sv = scrollView, let v = host?.view else { return }
            let t = g.translation(in: sv)
            switch g.state {
            case .changed:
                sv.pulling = true
                v.transform = CGAffineTransform(translationX: 0, y: max(0, t.y))
            case .ended, .cancelled, .failed:
                if g.state == .ended && (t.y > 120 || g.velocity(in: sv).y > 900) {
                    parent.onPullDown()
                } else {
                    UIView.animate(withDuration: 0.25, animations: { v.transform = .identity }, completion: { _ in sv.pulling = false })
                }
            default:
                break
            }
        }

        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            if g === doubleRecognizer { return true }
            guard g === pullRecognizer, let sv = scrollView, let pan = g as? UIPanGestureRecognizer else { return true }
            let v = pan.velocity(in: sv)
            return sv.zoomScale <= 1.01 && v.y > 0 && v.y > abs(v.x) * 1.2
        }

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            if g === doubleRecognizer { return true }
            return g === pullRecognizer && other.view !== scrollView
        }
    }
}

/// Keeps the picture's view the size of the box while it is not zoomed (the box changes with the window).
/// Only when the box's size changes: a layout pass during the first frames of a zoom (zoom scale still about 1) used to
/// put the picture back to its whole size and cancel the zoom a double tap had just started (R2-a-06).
final class ZoomScrollView: UIScrollView, UIGestureRecognizerDelegate {
    /// The pinch is recognised beside any drag. A pinch back was ignored whole once in ten on an iPad and left the
    /// picture enlarged (blind list B24): the likely cause is the pages' own drag taking the fingers first.
    /// UIScrollView is the delegate of its own recognisers and asks this method.
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        g === pinchGestureRecognizer && !TestSwitch.old("B24")
    }

    weak var content: UIView?
    var pulling = false
    private var laidOutFor: CGSize = .zero

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let content, bounds.size != laidOutFor, !isZooming, !pulling else { return }
        laidOutFor = bounds.size
        if zoomScale > minimumZoomScale + 0.001 { setZoomScale(minimumZoomScale, animated: false) }
        content.transform = .identity
        content.bounds = CGRect(origin: .zero, size: bounds.size)
        content.center = CGPoint(x: bounds.width / 2, y: bounds.height / 2)
        contentSize = bounds.size
    }
}
