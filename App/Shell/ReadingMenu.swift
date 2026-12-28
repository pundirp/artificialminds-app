import SwiftUI
import AMCore

/// The website's logo, the name drawn (its `#am-logo`), and the one way Home from every bar: one tap closes whatever is
/// over the tabs and shows Home with every card closed (AppModel.goHome).
struct BarLogo: View {
    @Environment(AppModel.self) private var model
    /// What VoiceOver calls it: "Home" over a tab, the app's name on the tabs, which have a Home button of their own.
    var label: String
    var identifier: String
    /// In a system toolbar, which offers an item no width: the drawing then keeps its own.
    var ownWidth = false
    /// The website's height on a wide page. It grows with the reader's text; the bar caps that.
    @ScaledMetric(relativeTo: .headline) private var height: CGFloat = 16
    @Environment(\.isHomeTab) private var isHomeTab

    var body: some View {
        Button { LogoTap.shared.tapped(model); model.goHome() } label: {
            LogoInk(home: isHomeTab)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { if isHomeTab { Opening.shared.place(logo: $0) } }
                .frame(maxWidth: height * 2203 / 276, maxHeight: height, alignment: .leading)
                .frame(width: ownWidth ? height * 2203 / 276 : nil)
        }
        .buttonStyle(InkStampStyle(height: height)).foregroundStyle(Theme.ink)
        .accessibilityLabel(Text(label)).accessibilityIdentifier(identifier)
    }
}

/// The logo under a finger, a pointer or a key: it is pressed like an ink stamp (InkStamp). It has no other pressed look, and what a finger
/// can reach stays where it is. Nothing waits for it, and the juggle runs inside it and knows nothing of it.
private struct InkStampStyle: ButtonStyle {
    /// The name's own height in points.
    var height: CGFloat
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.modifier(InkPress(down: configuration.isPressed, height: height))
            .frame(minHeight: 44).contentShape(Rectangle())
    }
}

private struct InkPress: ViewModifier {
    var down: Bool
    var height: CGFloat
    @Environment(\.scenePhase) private var phase
    @State private var press = Press()

    func body(content: Content) -> some View {
        let v = press.amount
        // The drawing has no lines to thicken. So under it lie two more of it, each moved by half of the ink that the website's line adds.
        let ink = max(0, v) * height * InkStamp.ink / 2 / 276
        ZStack {
            if v == 0, !press.pale, TestSwitch.force("PLAINREST") {
                content
            } else {
                content
                    .background {
                        if ink > 0 {
                            ZStack { content.offset(x: -ink, y: -ink * 0.4); content.offset(x: ink, y: ink * 0.4) }
                                .allowsHitTesting(false).accessibilityHidden(true)
                        }
                    }
                    .scaleEffect(1 - InkStamp.shrinks * v)
                    .offset(y: InkStamp.sinks * v * height)
                    .opacity(press.pale ? 0.55 : 1)
            }
        }
            .transaction { $0.animation = nil }
            .onChange(of: down) { press.finger(down) }
            .onChange(of: phase) { if phase != .active { press.rest() } }
            .onDisappear { press.rest() }
    }

    /// How far down the name is, by one clock of its own. With Reduce Motion it is paler while it is pressed, and does not move.
    @Observable @MainActor
    final class Press {
        private(set) var amount = 0.0
        private(set) var pale = false
        @ObservationIgnored private let clock = InkClock()
        @ObservationIgnored private var came: CFTimeInterval = 0

        func finger(_ down: Bool) {
            if InkPlay.still { rest(); pale = down; return }
            let from = amount, held = (CACurrentMediaTime() - came) * 1000
            if down {
                came = CACurrentMediaTime()
                amount = InkStamp.down(0, from: from)
                clock.run(0.061) { [weak self] t in self?.amount = InkStamp.down(t * 61, from: from) }
            } else if came > 0 {
                came = 0
                clock.run(0.5) { [weak self] t in
                    guard let self else { return }
                    if let v = InkStamp.up(t * 500, from: from, held: held) { amount = v } else { rest() }
                }
            }
        }

        func rest() {
            clock.stop()
            came = 0
            if amount != 0 { amount = 0 }
            if pale { pale = false }
        }
    }
}

/// The way one page back, before the logo, where the page behind is not Home (the owner, 23 December 2026): a plain
/// chevron and a thin line between it and the logo. Over Home the logo stands alone, as it goes to the same place.
struct BarBack: View {
    /// In a system toolbar, which keeps its own margin: the chevron then stands at the margin itself.
    var atMargin = false
    var action: () -> Void
    @State private var plays = 0
    var body: some View {
        HStack(spacing: 0) {
            Button { plays += 1; action() } label: {
                MovingInk("am-chevron-left", size: 20, plays: plays).frame(width: 44, height: 44, alignment: atMargin ? .leading : .center).contentShape(Rectangle())
            }
            .buttonStyle(.plain).foregroundStyle(Theme.ink)
            .accessibilityLabel(Text(Words.back)).accessibilityIdentifier("reader-back")
            Rectangle().fill(Theme.hair).frame(width: 1, height: 20).accessibilityHidden(true)
        }
    }
}

struct ReadingBar: View {
    @Environment(AppModel.self) private var model
    /// Set over the tabs, in the reader: one page back, as the edge swipe, Escape and VoiceOver's scrub go.
    var back: (() -> Void)? = nil
    /// The page behind is not Home: the bar shows the arrow.
    var arrow = false
    var contents: (() -> Void)? = nil
    /// The Menu's own row to the contents: it opens them and never closes them.
    var openContents: (() -> Void)? = nil
    var piece: Piece? = nil
    var url: URL? = SiteURL.root
    /// Over a page: the reader is more than one screen down an article. The Gallery is asked for on the tabs.
    var farDown: () -> Bool = { false }
    @State private var menu = false
    /// Top of page is offered: settled as the Menu opens.
    @State private var top = false
    @State private var settings = false
    @State private var afterClose: (() -> Void)?
    @State private var searching = false
    @State private var contentsPlays = 0
    @State private var searchPlays = 0

    var body: some View {
        let offersTop = top      // read here, so that the sheet never opens with the answer of the time before
        HStack(spacing: 0) {
            if let back, arrow { BarBack(action: back) }
            BarLogo(label: back == nil ? Words.appName : Words.Tab.home, identifier: back == nil ? "bar-title" : "reader-home")
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // the logo stays a label at the largest text
                .padding(.leading, back == nil ? 0 : arrow ? 12 : 14)        // the same 16 points from the edge as on the tabs
                .frame(maxWidth: .infinity, alignment: .leading)
            if let contents { icon("am-contents", Words.contents, plays: contentsPlays) { contentsPlays += 1; contents() } }
            else {
                icon("am-search", Words.search, plays: searchPlays) {
                    searchPlays += 1
                    if back == nil { model.showSearch = true }
                    else { openMenu(searching: true) }
                }.keyboardShortcut("f", modifiers: .command)
            }
            // The website's share panel, on the tabs too: the website's front page has one.
            if let url { ShareIcon(piece: piece, url: url).frame(width: 44, height: 44) }
            icon("am-menu", "Menu") { openMenu(searching: false) }
        }
        .foregroundStyle(Theme.ink).buttonStyle(.plain)
        .padding(.leading, back == nil ? 16 : 2).padding(.trailing, 4)
        // In a window smaller than the iPad's screen the system draws its three window buttons over the top left corner,
        // on the arrow or on the first letters of the name: a tap on Back opened them, and a second one closed the app
        // (Astra's review and Duet's walk 8, 27 December 2026). The bar starts beside them, and its paper stays as wide.
        .containerCornerOffset(.leading, sizeToFit: true)
        .frame(minHeight: 48).background(Theme.paper)
        .overlay(alignment: .bottom) { Divider() }
        .sheet(isPresented: $menu, onDismiss: {
            let next = afterClose
            afterClose = nil
            next?()
        }) {
            ReadingMenu(current: piece?.id, page: back == nil ? nil : url, searching: searching, overReader: back != nil, submit: { query in
                afterClose = {
                    model.searchQuery = query
                    model.searchSubmitted = true
                    model.showSearch = true
                }
                menu = false
            }, destination: { url, galleryLine, passage in
                afterClose = {
                    if passage { model.openResult(url, galleryLine: galleryLine) }
                    else { model.open(url) }
                }
                menu = false
            }, settings: {
                afterClose = { if back == nil { model.showSettings = true } else { settings = true } }
                menu = false
            }, toTop: offersTop ? {
                afterClose = { ReaderTop.scroll() }
                if back == nil { afterClose = { model.backToTop = BackToTop(tab: .gallery, count: model.backToTop.count + 1) } }
                menu = false
            } : nil, contents: openContents.map { open in {
                afterClose = open
                menu = false
            } }, select: { destination in
                // The current tile and its map heading just close the menu. A chapter
                // carries a fragment and still opens its own destination.
                if back != nil && destination == url {
                    afterClose = nil
                } else {
                    afterClose = { model.open(destination) }
                }
                menu = false
            }).environment(model)
        }
        .sheet(isPresented: $settings) { SettingsView().environment(model) }
    }

    private func icon(_ name: String, _ label: String, plays: Int = 0, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            MovingInk(name, size: 20, plays: plays).frame(width: 44, height: 44).contentShape(Rectangle())
        }.accessibilityLabel(Text(label))
    }

    private func openMenu(searching: Bool) {
        Opening.shared.way()
        self.searching = searching
        top = back != nil ? farDown() : model.tab == .gallery && model.galleryFarDown
        menu = true
    }
}

/// The Menu, as the website's (the owner, 23 December 2026): Search with Close beside it, the rows of what can be done in the
/// share panel's style, then "Articles" and the website's cards: full rows alone at first, and Load more under them.
private struct ReadingMenu: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var current: String?
    /// The address of the page under the Menu; none on the tabs.
    var page: URL?
    var searching: Bool
    var overReader: Bool
    var submit: (String) -> Void
    var destination: (URL, String?, Bool) -> Void
    var settings: () -> Void
    /// On an article, an experiment or the Still Point collection, and there more than one screen down (the owner, 23 December 2026).
    var toTop: (() -> Void)?
    /// None where the open page has no contents, and on the tabs.
    var contents: (() -> Void)?
    var select: (URL) -> Void
    @State private var query = ""
    @State private var map = false
    @State private var resultsVisible = false
    @State private var submitted = false
    @State private var focus = false
    @State private var drag = DragGuard()
    @State private var width: CGFloat?
    /// After Load more, until the Menu closes.
    @State private var all = false
    /// How often each row was tapped: its icon moves once for each.
    @State private var plays: [String: Int] = [:]

    var body: some View {
        if resultsVisible {
            SearchContent(query: Binding(get: { query }, set: { value in
                if query != value { submitted = false }
                query = value
            }), submitted: $submitted, readerDestination: destination)
        } else {
            menuBody
        }
    }

    private func runSearch() {
        focus = false
        let words = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty else { return }
        let term = String(words.prefix(SearchCap.characters))
        // A reader may itself be presented over Search. Keep both that query
        // and the current reading stack intact until a destination is chosen.
        if overReader {
            query = term
            submitted = true
            resultsVisible = true
        } else {
            submit(term)
        }
    }

    private var menuBody: some View {
        let shown = (model.index?.pieces ?? []).filter { $0.status.isShown }
        let pages = shown.filter { $0.kind == .essay || $0.kind == .gallery }
        let filter = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let about = "About Artificial Minds"
        let showAbout = !filter.isEmpty && !onAbout && ReaderSearch.matches(about, query: filter)
        return VStack(spacing: 0) {
            SheetHeader(close: Words.close, escape: false) { dismiss() } lead: {
                SearchField(text: $query, focused: $focus, label: Words.search, id: "menu-field", onSubmit: runSearch, onEscape: { dismiss() })
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if map || !filter.isEmpty {
                        if filter.isEmpty {
                            // The way back from the site map to the articles.
                            row("am-chevron-left", Words.articles, id: "menu-articles", first: true) { map = false }
                                .padding(.bottom, SheetGrid.first)
                        }
                        if filter.isEmpty { SiteMapList(drag: drag, select: select) }
                        else { ArticleMap(query: filter, drag: drag, select: select) }
                        if !filter.isEmpty && !showAbout && !shown.contains(where: { page in
                            ReaderSearch.matches(page.title, query: filter) ||
                            page.chapters.contains { ReaderSearch.matches($0.title, query: filter) }
                        }) {
                            row("am-search", Words.search, id: "menu-full-search", first: true, action: runSearch)
                        }
                    } else if let width {
                        actions
                        SheetHeading(text: Words.articles)
                            .accessibilityAddTraits(.isHeader).accessibilityIdentifier("menu-heading")
                        MenuCards(pages: pages, current: current, width: width, drag: drag, all: $all, select: select)
                    }
                    // Under what the typed words find.
                    VStack(alignment: .leading, spacing: 0) {
                        if !filter.isEmpty { row("am-site-map", "Full site map", id: "menu-map", action: openMap) }
                        if showAbout { row("am-about", about, id: "menu-about", action: openAbout) }
                    }.padding(.top, SheetGrid.between).padding(.bottom, SheetGrid.foot)      // Load more stands clear of the screen's foot
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, SheetGrid.first).watchesDrags(drag)
            }.scrollDismissesKeyboard(.interactively)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
                .id("\(map) \(filter)")
        }.onSheetGrid().background(Theme.paper).roomForKeyboard().buttonStyle(.plain)
            .closesOnEscape { dismiss() }
            .task {
                guard searching else { return }
                try? await Task.sleep(for: .milliseconds(350))        // as Search: once the sheet is up
                focus = true
            }
    }

    private func openMap() { focus = false; map = true; query = "" }
    private func openAbout() { select(Self.about) }
    private static let about = SiteURL.root.appendingPathComponent("about/about.html")
    /// No row leads to the page it is on. The site map has none of these rows: it takes their place in the Menu.
    private var onAbout: Bool { page.map(SiteURL.key) == SiteURL.key(Self.about) }

    /// What can be done, in the website's order, with Settings, which the app has of its own, at the end, and a line under it.
    private var actions: some View {
        VStack(spacing: 0) {
            if let toTop { row("am-back-short", Words.topOfPage, id: "menu-top", first: true, turned: 90, action: toTop) }
            if let contents { row("am-contents", Words.contents, id: "menu-contents", first: toTop == nil, action: contents) }
            row("am-site-map", "Full site map", id: "menu-map", first: toTop == nil && contents == nil, action: openMap)
            if !onAbout { row("am-about", "About Artificial Minds", id: "menu-about", action: openAbout) }
            row("am-settings", Words.settings, id: "menu-settings", action: settings)
            SheetRule()
        }
    }

    private func row(_ icon: String, _ name: String, id: String, first: Bool = false, turned: Double = 0, action: @escaping () -> Void) -> some View {
        Button { drag.tap { plays[id, default: 0] += 1; action() } } label: {
            SheetRow(mark: .icon(icon, plays: plays[id] ?? 0, turned: turned), words: name, rule: !first)
        }
        .buttonStyle(SheetPress())
        .accessibilityLabel(name).accessibilityIdentifier(id)
    }
}

/// The titles and chapters that have the words typed in the Menu's field: each article's card, and its chapters under it.
struct ArticleMap: View {
    @Environment(AppModel.self) private var model
    var query: String
    /// The list's drags: a finger that scrolls it opens nothing.
    var drag: DragGuard
    var select: (URL) -> Void

    private struct Found: Identifiable { var id: String, page: Piece, number: String, rows: [SiteOutline.Row], ruled: Set<String> }

    private var found: [Found] {
        guard let index = model.index else { return [] }
        return index.pieces.filter { $0.status.isShown }.compactMap { page in
            let rows = SiteOutline.rows(of: page, in: index).filter { $0.part == .chapters }
            let all = ReaderSearch.matches(page.title, query: query)
            let shown = all ? rows : rows.filter { ReaderSearch.matches($0.title, query: query) }
            // No line over the first, nor over a row that belongs to the one over it: its chapter, or another of the same chapter.
            var chapter: [String: String] = [:], last = ""
            for r in rows { if !r.nested { last = r.id }; chapter[r.id] = last }
            let ruled = zip(shown, shown.dropFirst()).filter { !$1.nested || chapter[$0.id] != chapter[$1.id] }.map(\.1.id)
            return all || !shown.isEmpty ? Found(id: page.id, page: page, number: SiteOutline.number(of: page, in: index), rows: shown, ruled: Set(ruled)) : nil
        }
    }

    var body: some View {
        let found = self.found
        VStack(alignment: .leading, spacing: 0) {
            ForEach(found) { f in
                Button { drag.tap { select(f.page.url) } } label: {
                    ArticleCard(number: f.number, title: f.page.title, drawing: SiteCard.drawing(for: f.page), fallback: f.page.card?.url)
                }
                .padding(.top, f.id == found.first?.id ? 0 : SheetGrid.between)
                .padding(.bottom, f.rows.isEmpty ? 0 : SheetGrid.first)
                ForEach(f.rows) { row in
                    Button { drag.tap { select(row.url) } } label: {
                        SheetRow(mark: .numeral(row.number), words: row.title, rule: f.ruled.contains(row.id))
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(row.title)).accessibilityValue(Text(row.number))
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }
}
