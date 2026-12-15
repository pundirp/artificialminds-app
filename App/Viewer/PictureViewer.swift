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
///   the window alone. "About this picture" opens in the space the arrows and the place line use, so the picture
///   neither moves nor shrinks (blind B-06, C-12).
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

    /// Where Photos access is turned back on. The Mac keeps it in System Settings, Privacy & Security, Photos, not in
    /// the app's own settings. UNCHECKED (Mac): the pane's address opens System Settings from the sandboxed app.
    @MainActor static var photosSettings: String {
        Platform.isMac ? "x-apple.systempreferences:com.apple.preference.security?Privacy_Photos" : UIApplication.openSettingsURLString
    }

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
                            controls(pictures, i)
                        }
                    }
                    .frame(width: min(320, size.width * 0.38))
                    .padding(.trailing, 8)
                }
            } else {
                let picH = max(120, size.height - Self.topBar - Self.titleRow - Self.lower)
                let room = max(100, size.width - 24)
                let aspect = pictures.indices.contains(i) ? CGFloat(pictures[i].aspect) : 1
                let shownWidth = aspect > 0 ? min(room, picH * aspect) : room
                // The controls' column: as wide as the picture, and never narrower than a comfortable line.
                let column = min(room, max(shownWidth, min(room, 560)))
                VStack(spacing: 0) {
                    closeBar.frame(height: Self.topBar)
                    pages(pictures).frame(height: picH)
                    if pictures.indices.contains(i) {
                        controls(pictures, i).frame(width: column)
                    }
                    Spacer(minLength: 0)
                }
                .frame(width: size.width, height: size.height)
            }
        }
        // Nothing moves because a keyboard shows (blind C retest R2-C-01): the window's size alone sets the boxes.
        .ignoresSafeArea(.keyboard)
        .background(Theme.paper.ignoresSafeArea())
        .accessibilityAction(.escape) { dismiss() }   // VoiceOver's two-finger scrub closes the viewer (S-20)
        // Escape and the arrow keys, with the note open or not (B-07, S-21), through a UIKit key catcher.
        .background {
            KeyCatcher(escape: { dismiss() },
                       left: { if i > 0 { withAnimation { current = pictures[i - 1].id } } },
                       right: { if i + 1 < pictures.count { withAnimation { current = pictures[i + 1].id } } },
                       // The Mac: Command-+, Command-- and Command-0 zoom the picture shown, for a mouse with no pinch.
                       zoom: Platform.isMac ? { step in NotificationCenter.default.post(name: ZoomHost.keyZoom, object: step) } : nil)
                .frame(width: 1, height: 1).accessibilityHidden(true)
        }
        .onAppear { if current.isEmpty { current = startID } }
        .alert(Words.photosNotAllowed, isPresented: $deniedAlert) {
            // Screen Time's restriction cannot be changed in the app's settings: no Settings button then (S-32).
            if !restricted {
                Button(Words.settings) { if let u = URL(string: Self.photosSettings) { openURL(u) } }
            }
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
            .macHover()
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

    /// The title row, then the space below it that holds the arrows and the place line, or the note.
    private func controls(_ pictures: [Picture], _ i: Int) -> some View {
        let p = pictures[i]
        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 8) {
                Text("\u{201C}\(p.title)\u{201D}")
                    .font(Theme.serif(20, relativeTo: .title3).italic())
                    .foregroundStyle(Theme.inkSoft)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                if Self.noteText(p) != nil {
                    Button { withAnimation(.easeOut(duration: 0.2)) { showNote.toggle() } } label: {
                        InkIcon("am-about", size: 18).foregroundStyle(Theme.grey)
                            .frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                    .macHover()
                    .accessibilityLabel(Text("About this picture"))   // Draft words: for the owner's approval.
                    .accessibilityIdentifier("viewer-about")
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
                        Button { UIPasteboard.general.url = link; flash(Words.linkCopied) } label: {
                            InkLabel(title: Words.copyLink, icon: "am-copy-link")
                        }
                    }
                    Button { save(p) } label: { InkLabel(title: "Save to Photos", icon: "am-download") }   // Draft words.
                    #if targetEnvironment(macCatalyst)
                    // The Mac: the file as published into Downloads, as Safari's "Save Image to Downloads".
                    Button { saveToDownloads(p) } label: { InkLabel(title: "Save to Downloads", icon: "am-download") }   // Draft words.
                    #endif
                } label: {
                    InkIcon("am-menu", size: 22).foregroundStyle(Theme.inkSoft)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .macHover()
                .background { ShareAnchor(target: $shareTarget).accessibilityHidden(true) }
                .accessibilityLabel(Text("More"))
            }
            .frame(height: Self.titleRow)

            ZStack(alignment: .top) {
                if showNote, let note = Self.noteText(p) {
                    ScrollView {
                        Text(note).font(Theme.serif(16)).lineSpacing(4).foregroundStyle(Theme.inkSoft)
                            .frame(maxWidth: 640, alignment: .leading)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 4)
                            .padding(.bottom, 8)
                            .accessibilityIdentifier("viewer-note")
                    }
                    .transition(.opacity)
                } else {
                    VStack(spacing: 0) {
                        HStack {
                            arrow(to: i > 0 ? pictures[i - 1] : nil, number: i, icon: "am-back", key: .leftArrow)
                            Spacer()
                            arrow(to: i + 1 < pictures.count ? pictures[i + 1] : nil, number: i + 2, icon: "am-next", key: .rightArrow)
                        }
                        .frame(height: 56)
                        Place(index: i, count: pictures.count, status: status)
                            .padding(.horizontal, 6)
                    }
                    .transition(.opacity)
                }
            }
            .frame(height: Self.lower, alignment: .top)
            .clipped()
        }
        // The viewer's words follow the text size up to XXL and stop there: its boxes are fixed so the picture never
        // moves, and at the accessibility sizes the title was cut, the numbers crowded the place line and the note ran
        // into the arrows (blind A30). The note scrolls in its space; the title takes two lines and then shrinks a little.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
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
            .macHover()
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
            let f: Fetched?
            do { f = try await fetcher.file(p.file, expected: nil) } catch StoreError.full {
                // It arrived, but the device had no room for it: the line says so (hunt app-review-4).
                flash(Words.deviceFull); return
            } catch { f = nil }
            guard let data = f?.data, UIImage(data: data) != nil else { flash(Words.needsConnection); return }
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

    #if targetEnvironment(macCatalyst)
    /// The Mac only: the picture as published into the Downloads folder, under its title, never over another file.
    private func saveToDownloads(_ p: Picture) {
        guard !saving.contains(p.id) else { return }
        saving.insert(p.id)
        Task { @MainActor in
            defer { saving.remove(p.id) }
            guard let fetcher = model.fetcher else { return }
            let f = try? await fetcher.file(p.file, expected: nil)
            guard let data = f?.data, UIImage(data: data) != nil else { flash(Words.needsConnection); return }
            do {
                _ = try DownloadsFolder.write(data, name: p.title, ext: p.file.pathExtension)
                flash("Saved to Downloads")   // Draft words.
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
                    failedText: Words.needsConnection)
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
/// On the Mac: a trackpad's pinch and a double click zoom as on the iPad; Command with the scroll wheel and Command-+,
/// Command-- and Command-0 zoom too, for a mouse; there is no pull (Close and Escape close the viewer).
struct ZoomHost: UIViewRepresentable {
    var content: AnyView
    var isCurrent: Bool
    var onPullDown: () -> Void

    /// Posted by the viewer's zoom keys on the Mac, with the step (+1, -1, 0) as the object; the picture shown answers.
    static let keyZoom = Notification.Name("am.viewer.keyZoom")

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

        #if targetEnvironment(macCatalyst)
        // The Mac has no pull: dragging a picture with the mouse is not how a Mac closes a view, and the scroll view's
        // pan then waits on nothing a trackpad's scrolling might never reach. Command with the wheel or a two-finger
        // scroll zooms instead, for a mouse that has no pinch. UNCHECKED (Mac): scroll events reach a pan recognizer
        // that allows scroll types and no touch types.
        let wheel = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.wheelZoom(_:)))
        wheel.allowedScrollTypesMask = .all
        wheel.allowedTouchTypes = []
        wheel.delegate = context.coordinator
        sv.addGestureRecognizer(wheel)
        context.coordinator.wheelRecognizer = wheel
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Coordinator.keyZoom(_:)),
                                               name: Self.keyZoom, object: nil)
        #else
        let pull = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pull(_:)))
        pull.delegate = context.coordinator
        // One finger only: two fingers are a pinch, never a pull, even when their middle moves down.
        pull.maximumNumberOfTouches = 1
        sv.addGestureRecognizer(pull)
        // The scroll view's own pan waits for the pull to fail (it fails at once unless the drag is downward with the
        // picture whole), so a pull down is not taken by it (fix-shell CI run 48906633311: the pull did nothing).
        sv.panGestureRecognizer.require(toFail: pull)
        context.coordinator.pullRecognizer = pull
        #endif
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
        weak var wheelRecognizer: UIPanGestureRecognizer?
        weak var doubleRecognizer: UITapGestureRecognizer?

        init(_ parent: ZoomHost) { self.parent = parent }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { host?.view }

        /// Back at the whole picture: exactly the box again.
        func scrollViewDidEndZooming(_ sv: UIScrollView, with view: UIView?, atScale scale: CGFloat) {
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

        #if targetEnvironment(macCatalyst)
        /// Command with the wheel or a two-finger scroll zooms about the pointer: the point under it stays under it.
        /// UNCHECKED (Mac): which way of turning the wheel zooms in.
        @objc func wheelZoom(_ g: UIPanGestureRecognizer) {
            guard g.state == .changed || g.state == .ended, let sv = scrollView, let v = host?.view else { return }
            let dy = g.translation(in: sv).y
            g.setTranslation(.zero, in: sv)
            let scale = min(sv.maximumZoomScale, max(sv.minimumZoomScale, sv.zoomScale * exp(dy / 300)))
            guard abs(scale - sv.zoomScale) > 0.0001 else { return }
            let inPicture = g.location(in: v)                    // the picture's own points, before the zoom
            let inSV = g.location(in: sv)
            let onScreen = CGPoint(x: inSV.x - sv.contentOffset.x, y: inSV.y - sv.contentOffset.y)
            sv.setZoomScale(scale, animated: false)
            let maxX = max(0, sv.contentSize.width - sv.bounds.width), maxY = max(0, sv.contentSize.height - sv.bounds.height)
            sv.contentOffset = CGPoint(x: min(maxX, max(0, inPicture.x * scale - onScreen.x)),
                                       y: min(maxY, max(0, inPicture.y * scale - onScreen.y)))
        }

        /// Command-+, Command-- and Command-0 from the viewer's keys: only the picture shown answers, about the middle of
        /// what shows.
        @objc func keyZoom(_ n: Notification) {
            guard parent.isCurrent, let step = n.object as? Int, let sv = scrollView, let v = host?.view else { return }
            if step == 0 { sv.setZoomScale(1, animated: true); return }
            let scale = min(sv.maximumZoomScale, max(sv.minimumZoomScale, sv.zoomScale * (step > 0 ? 1.5 : 1 / 1.5)))
            let mid = sv.convert(CGPoint(x: sv.bounds.midX, y: sv.bounds.midY), to: v)
            let w = sv.bounds.width / scale, h = sv.bounds.height / scale
            sv.zoom(to: CGRect(x: mid.x - w / 2, y: mid.y - h / 2, width: w, height: h), animated: true)
        }
        #endif

        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            // The Mac's wheel zooms only with Command held; a plain scroll stays the scroll view's.
            if g === wheelRecognizer { return g.modifierFlags.contains(.command) }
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
final class ZoomScrollView: UIScrollView {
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
