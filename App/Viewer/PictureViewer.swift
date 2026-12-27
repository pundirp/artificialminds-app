import SwiftUI
import UIKit
import Photos
import AMCore

/// The picture viewer: the picture, then its words, then the way to the pictures either side.
///
/// The owner, 26 December 2026: the picture is centred on the page, and does not move when the "i" opens its words. So:
/// - The advance row (the arrows with their numbers, "60 of 99" between them, and over them the line with its grip, which
///   shows where this picture is and takes a drag through all of them: PictureLine) stands at the bottom of the screen and never moves.
/// - Over it, at the full width of the text column: the title with the "i" and the dots at the right of its line. They stand
///   in one place too. The note opens over the title, in the room that every picture leaves for its own (PictureStand).
/// - At the accessibility text sizes the words have the lower half of the page, and scroll there.
///
/// Kept from before (fix-shell, 11 December 2026):
/// - Nothing moves because a panel opens (B-06, C-12), and the buttons stand in one place from picture to picture
///   (build 9, item 12).
/// - Controls never sit on the picture (B-09).
/// - Pinch and double tap zoom inside the picture's own box, which clips it (B-08); pull down closes; the arrow keys
///   go to the pictures either side and Escape closes (B-07, B-19).
/// - On a phone held sideways, the words and the advance row stand in a column beside the picture.
struct PictureViewer: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    var startID: String
    @State private var current: String

    init(startID: String) {
        self.startID = startID
        let start = PictureFlight.shared.start.flatMap { $0.picture == startID ? $0 : nil }
        _start = State(initialValue: start)
        _ground = State(initialValue: start?.from == nil ? 1 : 0)
        _controls = State(initialValue: start?.from == nil ? 1 : 0)
        _current = State(initialValue: startID)   // the first frame shows the chosen picture, not picture 1 (S-22)
    }
    /// The thumbnail this viewer came from, and the picture on its way from it or back (PictureFlight).
    @State private var start: PictureFlight.Start?
    @State private var trip: FlyingPicture.Trip?
    @State private var arrived = false
    @State private var leaving = false
    /// The picture goes with the rest of the viewer: there is no thumbnail for it to go back to.
    @State private var fading = false
    @State private var ground: Double
    @State private var controls: Double
    @State private var place = ViewerPlace()
    /// A hand is at the line: its own number shows, so "21 of 99" steps aside.
    @State private var lineRead = false
    @State private var showNote = false
    /// Taps on the two arrows: each moves once for a tap.
    @State private var backPlays = 0
    @State private var nextPlays = 0
    /// Saves that have started: a small picture falls into a tray for each, in the place of the three dots.
    @State private var saves = 0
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
    /// The text column's widest: a comfortable line on an iPad, centred under the picture.
    static let textColumn: CGFloat = 640
    /// Clear at each side of the picture and the words.
    static let side: CGFloat = 12
    /// The title row's two buttons, "About this picture" and More, 44 points each with a gap between.
    static let buttonGap: CGFloat = 8
    static let buttonsWidth: CGFloat = 44 + buttonGap + 44
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var noteLine: CGFloat = 25
    /// The words where they scroll as one, beside a phone's picture or at the accessibility sizes: at their top again for each picture.
    @State private var page = ScrollPosition(edge: .top)
    /// The height those words show at once.
    @State private var shownHeight: CGFloat = 0
    /// The height of the words themselves, as the scroll view has it now, and the place it must be tall enough to move to.
    @State private var pageHeight: CGFloat = 0
    @State private var wanted: CGFloat?

    /// The note has opened under a title that scrolls with it. When less than two of its lines would show, the words move up to it,
    /// so the "i" always shows something. The picture stays.
    private func noteOpened(_ note: CGRect) {
        guard showNote, shownHeight > 0, note.minY + noteLine * 2 > shownHeight else { return }
        wanted = min(note.minY - shownHeight * 0.3, note.maxY - shownHeight)
        moveUp()
    }

    /// The note is laid out a moment before the words have grown by it, and they move no further than their own end.
    private func moveUp() {
        guard let to = wanted, pageHeight - shownHeight >= to - 1 else { return }
        wanted = nil
        withAnimation(Calm.on ? nil : .easeOut(duration: 0.3)) { page.scrollTo(y: to) }
    }

    /// The title, its buttons and the note as one page of words.
    private func scrollingWords(_ p: Picture) -> some View {
        ScrollView { words(p).coordinateSpace(.named("viewer-page")) }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .scrollPosition($page)
            .onScrollGeometryChange(for: CGFloat.self, of: \.containerSize.height) { _, h in shownHeight = h }
            .onScrollGeometryChange(for: CGFloat.self, of: \.contentSize.height) { _, h in pageHeight = h; moveUp() }
    }

    var body: some View {
        let pictures = model.index?.pictures.filter { $0.retired == nil } ?? []
        let i = pictures.firstIndex { $0.id == current } ?? 0
        GeometryReader { g in
            let size = g.size
            let sideways = size.width > size.height && size.height < 600
            if sideways {
                HStack(spacing: 0) {
                    pages(pictures, nil)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    VStack(spacing: 0) {
                        closeBar.frame(height: Self.topBar)
                        if pictures.indices.contains(i) {
                            scrollingWords(pictures[i])
                            advance(pictures, i, window: size.width)
                        }
                    }
                    .frame(width: min(320, size.width * 0.38))
                    .padding(.trailing, 8)
                }
            } else {
                let text = min(size.width - Self.side * 2, Self.textColumn)
                VStack(spacing: 0) {
                    closeBar.frame(height: Self.topBar)
                    GeometryReader { p in
                        let stand = PictureStand(width: p.size.width - Self.side * 2, height: p.size.height, halves: typeSize.isAccessibilitySize)
                        let room = ViewerRoom(stand: stand, column: max(1, text), size: typeSize)
                        ZStack(alignment: .top) {
                            pages(pictures, room).frame(height: CGFloat(stand.room))
                            if pictures.indices.contains(i) {
                                Group {
                                    if stand.halves {
                                        scrollingWords(pictures[i]).frame(height: max(1, p.size.height - CGFloat(stand.room))).padding(.top, CGFloat(stand.room))
                                    } else {
                                        standingWords(pictures[i], room)
                                    }
                                }
                                .frame(width: max(0, text))
                            }
                        }
                        .frame(width: p.size.width, height: p.size.height, alignment: .top)
                    }
                    if pictures.indices.contains(i) { advance(pictures, i, window: size.width).frame(width: max(0, text)) }
                }
                .frame(width: size.width, height: size.height)
            }
        }
        // Nothing moves because a keyboard shows (blind C retest R2-C-01): the window's size alone sets the boxes.
        .ignoresSafeArea(.keyboard)
        .background(Theme.paper.opacity(ground).ignoresSafeArea())
        .overlay {
            if let trip { GeometryReader { _ in FlyingPicture(state: trip) }.ignoresSafeArea() }
        }
        .modifier(OverTheGallery(on: start?.from != nil))
        .onAppear { arrive(pictures) }
        .onDisappear {
            PictureFlight.shared.moveAgain()
            if let start, PictureFlight.shared.start == start { PictureFlight.shared.done() }
        }
        .onKeyPress(.escape) { close(); return .handled }
        .accessibilityAction(.escape) { close() }   // VoiceOver's two-finger scrub closes the viewer (S-20)
        // Escape and the arrow keys, with the note open or not (B-07, S-21), through a UIKit key catcher.
        .background {
            KeyCatcher(escape: { close() },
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
        .onDisappear { Spoken.shared.pictureClosed() }
        .overlay { if ProcessInfo.processInfo.arguments.contains("-uiTestingRooms") { RoomProbe(pictures: model.index?.pictures.filter { $0.retired == nil } ?? []).allowsHitTesting(false) } }
        .modifier(SpokenTrace())
    }

    // MARK: From the thumbnail and back

    /// The picture moves from its thumbnail to its place, and the rest of the viewer comes up round it.
    private func arrive(_ pictures: [Picture]) {
        guard !arrived, trip == nil, let start, let from = start.from, let p = pictures.first(where: { $0.id == startID }),
              let image = drawing(of: p) else {
            ground = 1; controls = 1; arrived = true
            if start != nil { Task { @MainActor in try? await Task.sleep(for: .milliseconds(50)); PictureFlight.shared.moveAgain() } }
            return
        }
        trip = .init(picture: p, image: image, rect: from, mark: 0)
        PictureFlight.shared.away = start.key
        Task { @MainActor in
            // The first layout tells where the picture belongs.
            try? await Task.sleep(for: .milliseconds(16))
            for _ in 0..<6 where place.home(p) == nil { try? await Task.sleep(for: .milliseconds(16)) }
            PictureFlight.shared.moveAgain()
            guard !leaving else { return }
            guard let home = place.home(p) else { return land() }
            model.trace("picture opens from \(NSCoder.string(for: from)) to \(NSCoder.string(for: home))")
            withAnimation(.timingCurve(0.2, 0.6, 0.3, 1, duration: 0.3 * Calm.second)) { trip?.rect = home; trip?.mark = 1 }
            withAnimation(.easeOut(duration: 0.3 * Calm.second)) { ground = 1 }
            withAnimation(.easeOut(duration: 0.18 * Calm.second).delay(0.12 * Calm.second)) { controls = 1 }
            try? await Task.sleep(for: .seconds(0.32 * Calm.second))
            if !leaving { land() }
        }
    }

    private func land() {
        PictureFlight.still { trip = nil; arrived = true; ground = 1; controls = 1 }
        PictureFlight.shared.away = nil
    }

    private func drawing(of p: Picture) -> UIImage? {
        let large = p.file(atLeast: 1200)
        return DecodedPictures.atHand(large, model.listedHash(large)) ?? DecodedPictures.atHand(p.smallFile, model.listedHash(p.smallFile))
    }

    /// Every way out of the viewer. Opened from the Gallery, the picture on show goes back into its own thumbnail there. One
    /// that is zoomed, or whose thumbnail cannot be seen, fades where it is.
    private func close(pulled: CGFloat = 0) {
        guard !leaving else { return }
        guard let start else { return dismiss() }
        leaving = true
        let flight = PictureFlight.shared
        guard start.from != nil, !Calm.on else { flight.holdStill(); return dismiss() }
        let p = model.index?.pictures.first { $0.id == current }
        let home = trip?.rect ?? p.flatMap { place.home($0) }?.offsetBy(dx: 0, dy: pulled)
        let key = current == start.picture ? start.key : current
        flight.landing = current
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(34))        // the Gallery's row comes into sight under the viewer
            if let p, let home, let image = drawing(of: p), !place.zoomed, !home.intersects(place.bar.insetBy(dx: 0, dy: 1)), let to = flight.place(key) {
                model.trace("picture closes from \(NSCoder.string(for: home)) to \(NSCoder.string(for: to))")
                if trip == nil { PictureFlight.still { trip = .init(picture: p, image: image, rect: home, mark: 1) } }
                flight.away = key
                await Task.yield()
                withAnimation(.timingCurve(0.2, 0.6, 0.3, 1, duration: 0.26 * Calm.second)) { trip?.rect = to; trip?.mark = 0 }
                withAnimation(.easeOut(duration: 0.26 * Calm.second)) { ground = 0 }
                withAnimation(.easeOut(duration: 0.15 * Calm.second)) { controls = 0 }
                try? await Task.sleep(for: .seconds(0.28 * Calm.second))
            } else {
                withAnimation(.easeOut(duration: 0.2)) { ground = 0; controls = 0; fading = true }
                try? await Task.sleep(for: .milliseconds(210))
            }
            flight.holdStill()
            dismiss()
            flight.done()
        }
    }

    private var closeBar: some View {
        HStack {
            Spacer()
            Button { close() } label: {
                InkIcon("am-close", size: 28).foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .accessibilityLabel(Words.close)
            .accessibilityIdentifier("viewer-close")
            .keyboardShortcut(.cancelAction)     // Escape (B-07, B-19)
        }
        .padding(.horizontal, 12)
        .opacity(controls)
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { place.bar = $0 }
    }

    /// `room` is nil on a phone held sideways, where the picture has the height to itself.
    private func pages(_ pictures: [Picture], _ room: ViewerRoom?) -> some View {
        place.room = room
        let shown = trip == nil && (arrived || start?.from == nil)
        return TabView(selection: $current) {
            ForEach(pictures) { p in
                ZoomablePicture(picture: p, isCurrent: p.id == current, shown: shown, place: place, room: room, onPullDown: { close(pulled: $0) }).tag(p.id)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .opacity(fading ? 0 : 1)
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { place.pages = $0 }
        .onChange(of: current) { _, id in
            showNote = false
            place.zoomed = false
            wanted = nil
            page.scrollTo(edge: .top)
            // The gallery comes back at this picture's row, after the viewer closes or after a quit (C-21).
            LastPlace.save(id, LastPlace.galleryPicture)
            Spoken.shared.pictureChanged(to: pictures.first { $0.id == id }?.title ?? "")
        }
    }

    /// The picture's note, or nil when it has no words: 19 of the 99 pictures carry an empty note, and their "About
    /// this picture" opened an empty space (ShellTests.testB06NoteOnlyWhereThereIsOne).
    static func noteText(_ p: Picture) -> String? {
        guard let n = p.note, !n.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return n
    }

    /// The title at the foot of the page, and over it the note when it is open. Neither the title nor the picture moves for it.
    /// A note that is longer than the room under the picture (a short phone, a larger text) scrolls there.
    private func standingWords(_ p: Picture, _ room: ViewerRoom) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)
            if showNote, let note = Self.noteText(p) {
                let tall = room.note(p), space = room.roomForNote(p)
                ScrollView { noteWords(note).padding(.bottom, tall > space ? MoreBelow.height : 0) }
                    .scrollIndicators(.hidden)
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(height: min(tall, space))
                    // Lines that go on under the edge fade there, so that a reader sees there are more.
                    .mask { if tall > space { MoreBelow() } else { Rectangle() } }
                    // A picture made larger goes behind the words.
                    .background(Theme.paper)
                    // A swipe over words that are whole goes to the pages under them.
                    .allowsHitTesting(tall > space)
                    .accessibilitySortPriority(-1)       // after the title, which stands under it
                    .padding(.bottom, CGFloat(PictureStand.rows(room.title(p)) - max(PictureStand.row, room.title(p))))
                    .transition(.opacity)
            }
            titleLine(p)
        }
        .accessibilityElement(children: .contain)
        .padding(.bottom, CGFloat(PictureStand.foot))
        .opacity(controls)
    }

    private func noteWords(_ note: String) -> some View {
        Text(note).font(Theme.serif(16)).lineSpacing(ViewerRoom.lineSpacing).foregroundStyle(Theme.inkSoft)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("viewer-note")
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The title with its two buttons at the right.
    private func titleLine(_ p: Picture) -> some View {
        // At the accessibility sizes the title needs the whole width: the buttons stand on a line over it.
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .bottom, spacing: ViewerRoom.gap))
        return layout {
            if typeSize.isAccessibilitySize { titleButtons(p) }
            Text(ViewerRoom.quoted(p.title))
                .font(Theme.serif(20, relativeTo: .title3).italic())
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("viewer-title")
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            if !typeSize.isAccessibilitySize { titleButtons(p) }
        }
    }

    /// The title with its buttons, then the note when it is open: they grow with the reader's text size and scroll together.
    private func words(_ p: Picture) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            titleLine(p).padding(.top, 6)
            if showNote, let note = Self.noteText(p) {
                noteWords(note)
                    .padding(.top, 2)
                    .padding(.bottom, 12)
                    .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named("viewer-page")) }) { noteOpened($0) }
                    .transition(.opacity)
            }
        }
        .opacity(controls)
    }

    /// The advance row, at the bottom of the screen: the picture before, "60 of 99", the picture after, under the line
    /// that shows where this picture is in the collection. Its text stops growing at XXL, so the three stay on one row.
    private func advance(_ pictures: [Picture], _ i: Int, window: CGFloat) -> some View {
        VStack(spacing: 0) {
            GeometryReader { g in
                // As long as the website's line, in the middle of the row.
                PictureLine(pictures: pictures, index: i, window: window, row: g.size.width, reading: $lineRead) { n in
                    guard pictures.indices.contains(n), !leaving else { return }
                    PictureFlight.still { current = pictures[n].id }
                }
                .frame(width: min(g.size.width, PictureLine.length(in: window)))
                .frame(maxWidth: .infinity)
            }
            .frame(height: PictureLine.strip)
            ZStack {
                HStack(spacing: 0) {
                    arrow(to: i > 0 ? pictures[i - 1] : nil, number: i, of: pictures.count, forward: false)
                    Spacer(minLength: 0)
                    arrow(to: i + 1 < pictures.count ? pictures[i + 1] : nil, number: i + 2, of: pictures.count, forward: true)
                }
                PlaceCount(index: i, count: pictures.count, status: status, aside: lineRead).padding(.horizontal, Self.arrowWidth + 4)
            }
            .frame(height: 48)
            .zIndex(1)               // the arrows keep all of their room where the line's band ends over them
        }
        .padding(.bottom, 4)
        .opacity(controls)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    /// "About this picture" and More, in fixed places. A picture with no note keeps an empty place where its "About
    /// this picture" would be, so More never moves from picture to picture (build 9, item 12).
    private func titleButtons(_ p: Picture) -> some View {
        HStack(spacing: Self.buttonGap) {
            if Self.noteText(p) != nil {
                Button { withAnimation(Calm.on ? nil : .easeOut(duration: 0.2)) { showNote.toggle(); wanted = nil } } label: {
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
                MovingInk("am-download", rest: "am-menu", size: 22, plays: saves).foregroundStyle(Theme.inkSoft)
                    .frame(width: 44, height: 44, alignment: .trailing).contentShape(Rectangle())
            }
            .background { ShareAnchor(target: $shareTarget).accessibilityHidden(true) }
            .accessibilityLabel(Text("More"))
        }
        .frame(width: Self.buttonsWidth)
    }

    static let arrowWidth: CGFloat = 72

    @ViewBuilder
    private func arrow(to p: Picture?, number: Int, of count: Int, forward: Bool) -> some View {
        if let p {
            Button {
                if forward { nextPlays += 1 } else { backPlays += 1 }
                withAnimation { current = p.id }
            } label: {
                HStack(spacing: 8) {
                    if !forward { MovingInk("am-back", size: 26, plays: backPlays) }
                    Text("\(number)").font(Theme.serif(15))
                    if forward { MovingInk("am-next", size: 26, plays: nextPlays) }
                }
                .foregroundStyle(Theme.ink)
                .frame(width: Self.arrowWidth, height: 48, alignment: forward ? .trailing : .leading)
                .contentShape(Rectangle())
            }
            .keyboardShortcut(forward ? .rightArrow : .leftArrow, modifiers: [])
            .accessibilityLabel(Text(forward ? Words.nextPicture(number, of: count) : Words.previousPicture(number, of: count)))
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { saves += 1 }      // the menu closes into the three dots first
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

/// The Gallery shows through while a picture comes from it or goes back to it. From anywhere else the viewer comes up as before.
private struct OverTheGallery: ViewModifier {
    var on: Bool
    func body(content: Content) -> some View {
        if on { content.presentationBackground(.clear) } else { content }
    }
}

/// Four corners, 10 points long, white with a dark edge, so they show on a light picture and on a dark one.
private final class CornerMarks: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        let b = bounds.insetBy(dx: 2, dy: 2), n: CGFloat = 9, path = UIBezierPath()
        for (x, y, dx, dy) in [(b.minX, b.minY, n, n), (b.maxX, b.minY, -n, n), (b.maxX, b.maxY, -n, -n), (b.minX, b.maxY, n, -n)] {
            path.move(to: CGPoint(x: x + dx, y: y)); path.addLine(to: CGPoint(x: x, y: y)); path.addLine(to: CGPoint(x: x, y: y + dy))
        }
        for (width, colour) in [(3.6, UIColor(white: 0, alpha: 0.75)), (2, .white)] as [(CGFloat, UIColor)] {
            let l = CAShapeLayer()
            l.path = path.cgPath; l.fillColor = nil; l.lineWidth = width; l.lineCap = .square; l.strokeColor = colour.cgColor
            layer.addSublayer(l)
        }
    }
    required init?(coder: NSCoder) { fatalError("not from a file") }
}

/// "1 of 99". A status ("Saved to Photos") stands in its place for a moment, so nothing moves to make room for it.
private struct PlaceCount: View {
    var index: Int
    var count: Int
    var status: String?
    /// The line shows its own number under a hand.
    var aside: Bool

    var body: some View {
        ZStack {
            HStack(spacing: 0) {
                Text("\(index + 1)").font(Theme.serif(15)).foregroundStyle(Theme.red)
                Text(" of \(count)").font(Theme.serif(15).lowercaseSmallCaps()).foregroundStyle(Theme.grey)
            }
            .accessibilityElement(children: .combine)
            .opacity(status == nil && !aside ? 1 : 0)
            if let status {
                Text(status).font(Theme.serif(15)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.7)
                    .accessibilityIdentifier("viewer-status")
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: status)
    }
}

/// One picture in its own box, zoomable inside it.
struct ZoomablePicture: View {
    @Environment(AppModel.self) private var model
    var picture: Picture
    var isCurrent: Bool
    var shown: Bool
    var place: ViewerPlace
    /// The rule for the picture's size and place, nil where it has the whole box.
    var room: ViewerRoom?
    var onPullDown: (CGFloat) -> Void

    var body: some View {
        GeometryReader { g in
            let box = CGSize(width: max(1, g.size.width - PictureViewer.side * 2), height: max(1, g.size.height))
            let tall = ViewerRoom.tall(picture, in: box, room)
            ZoomHost(content: AnyView(PictureFace(picture: picture, tall: tall).environment(model)), isCurrent: isCurrent, shown: shown,
                     aspect: picture.aspect, tall: tall, place: place, onPullDown: onPullDown)
                .padding(.horizontal, PictureViewer.side)
        }
        .accessibilityElement(children: .contain)
    }
}

/// The room a picture and its words have on the page, with the heights of the words themselves as they will be drawn.
@MainActor
struct ViewerRoom {
    var stand: PictureStand
    /// The width of the text column.
    var column: CGFloat
    var size: DynamicTypeSize

    static let lineSpacing: CGFloat = 4
    /// Between the title and its buttons.
    static let gap: CGFloat = 8
    static func quoted(_ title: String) -> String { "\u{201C}\(title)\u{201D}" }

    /// How tall a picture is drawn in its box: as wide or as tall as it fits, and with a rule no taller than its words leave room for.
    static func tall(_ p: Picture, in box: CGSize, _ room: ViewerRoom?) -> CGFloat {
        guard let room else { return min(box.width / CGFloat(max(p.aspect, 0.01)), box.height) }
        return room.tall(p)
    }

    func tall(_ p: Picture) -> CGFloat {
        CGFloat(stand.tall(aspect: p.aspect, title: title(p), note: note(p), lines: height("A\nA", 16, .body, italic: false, width: column)))
    }

    func note(_ p: Picture) -> CGFloat {
        guard let words = PictureViewer.noteText(p) else { return 0 }
        return height(words, 16, .body, italic: false, width: column)
    }
    func title(_ p: Picture) -> CGFloat {
        height(Self.quoted(p.title), 20, .title3, italic: true, width: column - PictureViewer.buttonsWidth - Self.gap)
    }
    func roomForNote(_ p: Picture) -> CGFloat {
        CGFloat(stand.roomForNote(tall: tall(p), title: title(p)))
    }

    private static var known: [String: CGFloat] = [:]

    /// The height of some words in the house serif, as the system lays them out in this width.
    private func height(_ words: String, _ points: CGFloat, _ style: UIFont.TextStyle, italic: Bool, width: CGFloat) -> CGFloat {
        let bold = UIAccessibility.isBoldTextEnabled
        let key = "\(points) \(size) \(bold) \(width) \(words)"
        if let h = Self.known[key] { return h }
        var traits: UIFontDescriptor.SymbolicTraits = italic ? .traitItalic : []
        if bold { traits.insert(.traitBold) }
        let family = UIFontDescriptor(fontAttributes: [.family: "Iowan Old Style"])
        let face = UIFont(descriptor: family.withSymbolicTraits(traits) ?? family, size: points)
        let font = UIFontMetrics(forTextStyle: style).scaledFont(for: face, compatibleWith: UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size)))
        let lines = NSMutableParagraphStyle()
        lines.lineSpacing = italic ? 0 : Self.lineSpacing
        let box = NSAttributedString(string: words, attributes: [.font: font, .paragraphStyle: lines])
            .boundingRect(with: CGSize(width: max(1, width), height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        let h = box.height.rounded(.up)
        Self.known[key] = h
        return h
    }
}

/// Words that go on under the edge of their room fade out over its last points.
private struct MoreBelow: View {
    static let height: CGFloat = 18
    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
            LinearGradient(colors: [.black, .black.opacity(0.1)], startPoint: .top, endPoint: .bottom).frame(height: Self.height)
        }
    }
}

/// The picture with the model's name drawn in its corner. Offline, the gallery's small copy (kept on the device)
/// stands in for the large one; with neither, the app's line for it, not an empty box (blind C-06).
private struct PictureFace: View {
    var picture: Picture
    var tall: CGFloat
    var body: some View {
        StoredImage(url: picture.file(atLeast: 1200), tint: picture.waitingColour,
                    contentMode: .fit, alt: picture.title, fallback: picture.file, moreFallbacks: [picture.smallFile],
                    failedText: Words.needsConnection, standIn: picture.smallFile)
            .aspectRatio(picture.aspect, contentMode: .fit)
            .overlay(alignment: .bottomTrailing) {
                if let maker = picture.maker, !maker.isEmpty {
                    MakerMark(text: maker, size: PictureStand.markSize, style: GalleryMarks.style(for: picture.id)).padding(.trailing, 12).padding(.bottom, 10)
                }
            }
            .frame(maxHeight: tall)
            // The picture and the model's name drawn on it keep their colours under Smart Invert (hunt app-review-5).
            .accessibilityIgnoresInvertColors()
            .accessibilityElement()
            .accessibilityLabel(picture.title)
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier("viewer-picture-\(picture.id)")
            // In the middle of its box, so every picture has its middle on one line, wide or tall.
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// A UIScrollView that zooms the picture inside its own box (pinch, double tap), and a pull down that closes the viewer
/// while the picture is not zoomed. The box clips the zoomed picture, so it never spills over the controls.
struct ZoomHost: UIViewRepresentable {
    var content: AnyView
    var isCurrent: Bool
    /// False while a copy of the picture is on its way. Then this one is all but clear, and a finger that is quicker still finds it.
    /// UIKit sees to that: a page that SwiftUI makes this faint gets no touch (seen in a test, 26 December 2026).
    var shown: Bool
    var aspect: Double
    /// How tall the whole picture is drawn, in the middle of the box.
    var tall: CGFloat
    var place: ViewerPlace
    /// How far the picture had been pulled down when the finger let it go.
    var onPullDown: (CGFloat) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> ZoomScrollView {
        let sv = ZoomScrollView()
        sv.alpha = shown ? 1 : 0.011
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
        sv.alpha = shown ? 1 : 0.011
        // A picture swiped away goes back to its whole view.
        if !isCurrent {
            if sv.zoomScale > 1.001 { sv.setZoomScale(1, animated: false) }
            context.coordinator.lastArea = nil
            sv.marks?.removeFromSuperview()
        }
    }

    @MainActor
    final class Coordinator: NSObject, UIScrollViewDelegate, UIGestureRecognizerDelegate {
        var parent: ZoomHost
        var host: UIHostingController<AnyView>?
        weak var scrollView: ZoomScrollView?
        weak var pullRecognizer: UIPanGestureRecognizer?
        weak var doubleRecognizer: UITapGestureRecognizer?

        init(_ parent: ZoomHost) { self.parent = parent }

        // MARK: The last zoomed area (the website's `#zmark`, 23 December 2026)

        /// The part of the box that showed before the reader zoomed out, and how large it was drawn.
        struct Area { var rect: CGRect; var zoom: CGFloat }
        var lastArea: Area?

        private func area(_ sv: UIScrollView) -> Area? {
            let z = sv.zoomScale, box = sv.bounds.size
            guard z > 1.001 else { return nil }
            let w = box.width / z, h = box.height / z
            return Area(rect: CGRect(x: min(box.width - w, max(0, sv.contentOffset.x / z)), y: min(box.height - h, max(0, sv.contentOffset.y / z)),
                                     width: w, height: h), zoom: z)
        }

        /// While two fingers close, the area near the pinch's largest zoom is the one that counts.
        func scrollViewDidZoom(_ sv: UIScrollView) {
            if parent.isCurrent { parent.place.zoomed = sv.zoomScale > 1.01 }
            guard let pinch = sv.pinchGestureRecognizer, [.began, .changed].contains(pinch.state), let now = area(sv) else { return }
            if lastArea.map({ now.zoom >= $0.zoom * 0.97 }) ?? true { lastArea = now }
        }

        /// The whole picture is back and at rest: four corners show where the reader was looking, for under half a second. Not
        /// after a zoom of less than 1.2 times, whose corners would be the picture's own, and not with Reduce Motion.
        private func showLastArea() {
            guard let last = lastArea, let sv = scrollView else { return }
            lastArea = nil
            let box = sv.bounds.size, h = min(parent.tall, box.height), w = min(box.width, h * parent.aspect)
            let rect = last.rect.intersection(CGRect(x: (box.width - w) / 2, y: (box.height - h) / 2, width: w, height: h))
            guard last.zoom >= 1.2, !Calm.on, parent.isCurrent, !rect.isNull, rect.width > 24, rect.height > 24 else { return }
            sv.marks?.removeFromSuperview()
            let marks = CornerMarks(frame: rect.insetBy(dx: -1, dy: -1))
            sv.addSubview(marks)
            sv.marks = marks
            UIView.animate(withDuration: 0.25 * Calm.second, delay: 0.19 * Calm.second, options: .curveEaseInOut, animations: { marks.alpha = 0 }, completion: { _ in marks.removeFromSuperview() })
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { host?.view }

        /// Back at the whole picture: exactly the box again.
        func scrollViewDidEndZooming(_ sv: UIScrollView, with view: UIView?, atScale scale: CGFloat) {
            // Pinched back almost to the whole picture: the rest of the way, so it is never left a little enlarged, where
            // a pull down does not close it.
            if scale > sv.minimumZoomScale + 0.001, scale < 1.12 { sv.setZoomScale(sv.minimumZoomScale, animated: true); return }
            guard scale <= sv.minimumZoomScale + 0.001, let v = view else { lastArea = nil; return }
            v.center = CGPoint(x: sv.bounds.width / 2, y: sv.bounds.height / 2)
            sv.contentSize = sv.bounds.size
            sv.contentOffset = .zero
            showLastArea()
        }

        @objc func doubleTap(_ r: UITapGestureRecognizer) {
            guard let sv = scrollView, let v = host?.view else { return }
            if sv.zoomScale > 1.01 {
                lastArea = area(sv)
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
                    parent.onPullDown(max(0, t.y))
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
final class ZoomScrollView: UIScrollView {
    weak var content: UIView?
    var pulling = false
    weak var marks: UIView?
    private var laidOutFor: CGSize = .zero

    /// The reader's next touch takes the corner marks away.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if event?.type == .touches { marks?.removeFromSuperview() }
        return super.hitTest(point, with: event)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let content, bounds.size != laidOutFor, !isZooming, !pulling else { return }
        laidOutFor = bounds.size
        marks?.removeFromSuperview()
        if zoomScale > minimumZoomScale + 0.001 { setZoomScale(minimumZoomScale, animated: false) }
        content.transform = .identity
        content.bounds = CGRect(origin: .zero, size: bounds.size)
        content.center = CGPoint(x: bounds.width / 2, y: bounds.height / 2)
        contentSize = bounds.size
    }
}

/// Temporary: the measured heights beside the heights that SwiftUI gives the same words.
struct RoomProbe: View {
    var pictures: [Picture]
    @State private var said = "waiting"
    var body: some View {
        Text(verbatim: said).font(.system(size: 1)).opacity(0.01).accessibilityIdentifier("room-probe")
            .task { try? await Task.sleep(for: .seconds(1)); measure() }
    }
    private func measure() {
        let host = UIHostingController(rootView: AnyView(EmptyView()))
        host.safeAreaRegions = []
        var n = 0, out: [String] = [], worst = 0.0, least = 0.0
        for size in [DynamicTypeSize.xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge] {
            for width in [296.0, 351, 366, 369, 378, 396, 406, 416, 640] as [CGFloat] {
                let room = ViewerRoom(stand: PictureStand(width: Double(width), height: 658), column: width, size: size)
                for p in pictures {
                    for note in [true, false] {
                        let w = note ? width : width - PictureViewer.buttonsWidth - ViewerRoom.gap
                        guard !note || PictureViewer.noteText(p) != nil else { continue }
                        let text = note ? Text(PictureViewer.noteText(p) ?? "").font(Theme.serif(16)) : Text(ViewerRoom.quoted(p.title)).font(Theme.serif(20, relativeTo: .title3).italic())
                        host.rootView = AnyView(text.lineSpacing(note ? ViewerRoom.lineSpacing : 0).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true).frame(width: w, alignment: .leading).dynamicTypeSize(size))
                        let real = host.sizeThatFits(in: CGSize(width: w, height: 10_000)).height, guess = note ? room.note(p) : room.title(p)
                        let d = Double(real - guess)
                        n += 1; worst = max(worst, d); least = min(least, d)
                        if abs(d) > 1.5 { out.append("\(size) \(Int(width)) \(note ? "note" : "title") \(p.id) \(Int(real))/\(Int(guess))") }
                    }
                }
            }
        }
        said = "done \(n), worst \(worst), least \(least), off \(out.count): " + out.prefix(60).joined(separator: "; ")
    }
}
