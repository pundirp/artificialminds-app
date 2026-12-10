import SwiftUI
import AMCore

/// Home, drawn by the app from the index (mock round 7, "Home, drawn by the app"). Three layouts by
/// window width: bands under 600, the list beside the open card from 600 to 999, columns from 1000.
///
/// Not yet to the mock: the slices are cropped centred, because the website's hand framing
/// (`frame`, `ink`, `bs`...) and the gallery's six-picture mosaic are not in the index yet; the
/// card motions (CardFX) are not played (mock "Not yet right").
struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let cards = model.index.map(HomeList.cards) ?? []
        // The width comes from a GeometryReader, not from state set by onGeometryChange: on the
        // iPhone simulator that feedback re-ran this body without end and the app never went idle
        // (sitting 2, CI run 1).
        GeometryReader { g in
            let width = g.size.width.rounded()
            Group {
                switch Layout.home(width: Double(width)) {
                case .bands: HomeBands(cards: cards, width: width)
                case .split: HomeSplit(cards: cards, width: width)
                case .columns: HomeColumns(cards: cards, width: width)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .refreshable { await model.pullToRefresh() }
    }
}

// MARK: - Shared pieces

struct HomeIntro: View {
    var copy: HomeCopy
    var large = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(copy.heading)
                .font(Theme.serif(large ? 40 : 26, relativeTo: .title))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            ForEach(copy.intro, id: \.self) { p in
                Text(p).font(Theme.serif(17)).lineSpacing(17 * 0.5 - 4).foregroundStyle(Theme.inkSoft)
            }
        }
    }
}

struct ContinueStrip: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        if let c = model.continueReading {
            Button {
                model.go(.reader(pieceID: c.piece.id, fragment: nil))
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    SmallCapsLabel(text: Words.continueReading)
                    Text(c.piece.title).font(Theme.serif(17)).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Rectangle().fill(Theme.hair)
                            Rectangle().fill(Theme.ink).frame(width: g.size.width * c.place.progress)
                        }
                    }
                    .frame(height: 2)
                    .accessibilityHidden(true)
                }
                .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("\(Int(c.place.progress * 100)) percent read"))
        }
    }
}

/// The date line under an open card: "December 2026" (the website shows months on Home).
func monthLine(_ d: PieceDate?) -> String? {
    guard let d, d.precision != .year else { return d.map { String($0.year) } }
    let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    return "\(months[d.month - 1]) \(d.year)"
}

/// The open card's words and Read pill (bands, beside the list, and the open column).
struct OpenCardPanel: View {
    @Environment(AppModel.self) private var model
    var card: HomeCard
    var titleSize: CGFloat = 26

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let pic = card.picture {
                StoredImage(url: pic.url, contentMode: .fit, alt: pic.alt)
                    .aspectRatio(pic.aspect ?? 1.4, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .onTapGesture { open() }
            }
            Text(card.piece.title)
                .font(Theme.serif(titleSize, relativeTo: .title2))
                .foregroundStyle(Theme.ink)
                .padding(.top, titleSize * 0.875)
                .padding(.bottom, titleSize * 0.375)
                .onTapGesture { open() }
                .accessibilityAddTraits(.isHeader)
            if let line = card.piece.card?.line ?? card.piece.description {
                Text(line).font(Theme.serif(16)).lineSpacing(5).foregroundStyle(Theme.inkSoft)
            }
            if let when = monthLine(card.piece.date) {
                Text(when).font(Theme.serif(16)).foregroundStyle(Theme.grey).padding(.top, 10)
            }
            Button(card.opensGallery ? Words.openGallery : Words.read) { open() }
                .buttonStyle(PillButtonStyle())
                .padding(.top, 18)
            ForEach(card.also) { other in
                Button {
                    model.go(.reader(pieceID: other.id, fragment: nil))
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        SmallCapsLabel(text: Words.alsoInProject)
                        Text(other.title).font(Theme.serif(17).italic()).foregroundStyle(Theme.ink)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.vertical, 10)
                    .overlay(alignment: .top) { Rectangle().fill(Theme.hair).frame(height: 1) }
                }
                .buttonStyle(.plain)
                .padding(.top, 14)
            }
        }
    }

    func open() {
        model.openHomeCard = card.id
        model.go(card.opensGallery ? .gallery : .reader(pieceID: card.piece.id, fragment: nil))
    }
}

/// A closed band: number, title, and the picture's slice at the right.
struct BandRow: View {
    var card: HomeCard
    var height: CGFloat
    var pictureShare: CGFloat
    var titleSize: CGFloat
    var isOpen = false

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Text(card.number)
                .font(Theme.serif(26, relativeTo: .title3))
                .foregroundStyle(isOpen ? Theme.red : Theme.ink)
                .frame(width: 34, alignment: .leading)
                .padding(.leading, 12)
                .padding(.top, 8)
            Text(card.piece.title)
                .font(Theme.serif(titleSize))
                .lineSpacing(titleSize * 0.18)
                .foregroundStyle(isOpen ? Theme.red : Theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 11)
                .padding(.trailing, 10)
            if let pic = card.picture {
                StoredImage(url: pic.url, alt: "")
                    .frame(width: min(height * pictureShare, 220), height: height)
                    .accessibilityHidden(true)
            }
        }
        .frame(height: height, alignment: .top)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Phones: the website's bands, opening in place

struct HomeBands: View {
    @Environment(AppModel.self) private var model
    var cards: [HomeCard]
    var width: CGFloat
    @State private var open: String?
    @AppStorage("introDismissed") private var introDismissed = false

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if !introDismissed {
                        HStack(alignment: .top) {
                            HomeIntro(copy: model.index?.home ?? .fallback)
                            Button { introDismissed = true } label: { Image(systemName: "xmark").font(.system(size: 18)) }
                                .frame(width: 44, height: 44)
                                .accessibilityLabel(Words.close)
                        }
                        .padding(.horizontal, Layout.side)
                        .padding(.top, 16)
                    }
                    ContinueStrip().padding(.horizontal, Layout.side)
                    VStack(spacing: 0) {
                        ForEach(Array(cards.enumerated()), id: \.element.id) { i, card in
                            VStack(spacing: 0) {
                                if i > 0 { Rectangle().fill(Theme.hair).frame(height: 1) }
                                if open == card.id {
                                    OpenCardPanel(card: card, titleSize: 26)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 20)
                                        .transition(.opacity)
                                } else {
                                    BandRow(card: card, height: CGFloat(Layout.bandHeight(width: Double(width))),
                                            pictureShare: CGFloat(card.opensGallery ? Layout.galleryPicturesPerBand : Layout.picturePerBand),
                                            titleSize: max(15, min(width * 0.041, 16)))
                                        .onTapGesture { toggle(card, proxy) }
                                }
                            }
                            .id(card.id)
                        }
                    }
                    .background(Theme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.hair, lineWidth: 1))
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                }
            }
        }
        .onAppear { open = model.openHomeCard }
    }

    func toggle(_ card: HomeCard, _ proxy: ScrollViewProxy) {
        withAnimation(Theme.change()) { open = (open == card.id) ? nil : card.id }
        // As on the website: scroll just enough to show the opened band.
        withAnimation(Theme.change()) { proxy.scrollTo(card.id, anchor: .top) }
    }
}

// MARK: - 600 to 999: the list at the left, the open card beside it

struct HomeSplit: View {
    @Environment(AppModel.self) private var model
    var cards: [HomeCard]
    var width: CGFloat
    @State private var open: String?

    var body: some View {
        let listWidth = min(400, max(300, width * 0.42))
        HStack(alignment: .top, spacing: 28) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(cards.enumerated()), id: \.element.id) { i, card in
                        if i > 0 { Rectangle().fill(Theme.hair).frame(height: 1) }
                        BandRow(card: card, height: CGFloat(Layout.splitBandHeight),
                                pictureShare: CGFloat(card.opensGallery ? Layout.splitGalleryPicturePerBand : Layout.splitPicturePerBand),
                                titleSize: 15.75, isOpen: open == card.id)
                            .onTapGesture { withAnimation(Theme.change()) { open = card.id } }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.hair, lineWidth: 1))
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
            .frame(width: listWidth)
            ScrollView {
                Group {
                    if let id = open, let card = cards.first(where: { $0.id == id }) {
                        OpenCardPanel(card: card, titleSize: 30).id(card.id).transition(.opacity)
                    } else {
                        VStack(alignment: .leading, spacing: 16) {
                            HomeIntro(copy: model.index?.home ?? .fallback, large: true)
                            ContinueStrip()
                        }
                    }
                }
                .padding(.top, 22)
                .padding(.bottom, 24)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 28)
        .onAppear { open = model.openHomeCard }
    }
}

// MARK: - 1000 and up: the website's columns

struct HomeColumns: View {
    @Environment(AppModel.self) private var model
    var cards: [HomeCard]
    var width: CGFloat
    @State private var open: String?

    var body: some View {
        // The heading column goes when the open card would get less than 420 points (mock round 7).
        let showHeading = width >= 1150
        let sliver = CGFloat(showHeading ? Layout.sliver : Layout.narrowSliver)
        HStack(alignment: .top, spacing: 0) {
            if showHeading {
                VStack(alignment: .leading, spacing: 16) {
                    HomeIntro(copy: model.index?.home ?? .fallback, large: true)
                    ContinueStrip()
                }
                .frame(width: min(360, width * 0.26))
                .padding(.trailing, 24)
            }
            ForEach(cards) { card in
                let isOpen = open == card.id
                VStack(alignment: .leading, spacing: 8) {
                    Text(card.number).font(Theme.serif(26)).foregroundStyle(isOpen ? Theme.red : Theme.ink)
                    if isOpen {
                        ScrollView { OpenCardPanel(card: card, titleSize: 28) }
                    } else if let pic = card.picture {
                        StoredImage(url: pic.url).frame(maxHeight: .infinity).accessibilityHidden(true)
                    }
                }
                .frame(width: isOpen ? nil : sliver)
                .frame(maxWidth: isOpen ? .infinity : sliver, maxHeight: .infinity, alignment: .top)
                .padding(.horizontal, 4)
                .overlay(alignment: .leading) { Rectangle().fill(Theme.hair).frame(width: 1) }
                .contentShape(Rectangle())
                .onTapGesture { withAnimation(Theme.change()) { open = isOpen ? nil : card.id } }
                .accessibilityElement(children: isOpen ? .contain : .combine)
                .accessibilityLabel(isOpen ? Text("") : Text("\(card.number). \(card.piece.title)"))
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .onAppear { open = model.openHomeCard ?? cards.first?.id }
    }
}
