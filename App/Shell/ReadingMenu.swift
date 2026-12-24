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

    var body: some View {
        Button { LogoTap.shared.tapped(); model.goHome() } label: {
            LogoInk()
                .frame(maxWidth: height * 2203 / 276, maxHeight: height, alignment: .leading)
                .frame(width: ownWidth ? height * 2203 / 276 : nil)
                .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).foregroundStyle(Theme.ink)
        .accessibilityLabel(Text(label)).accessibilityIdentifier(identifier)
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
    @FocusState private var focus: Bool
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
            HStack {
                InkIcon("am-search", size: 20)
                TextField(Words.search, text: $query).frame(minHeight: 44).focused($focus).submitLabel(.search)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .onSubmit { runSearch() }
                Button { dismiss() } label: {
                    InkIcon("am-close", size: 20).foregroundStyle(Theme.red).frame(width: 44, height: 44).contentShape(Rectangle())
                }.accessibilityLabel(Words.close)
            }.padding(.top, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if map || !filter.isEmpty {
                        if filter.isEmpty {
                            // The way back from the site map to the articles.
                            row("am-chevron-left", Words.articles, id: "menu-articles") { map = false }
                        }
                        if filter.isEmpty { SiteMapList(drag: drag, select: select) }
                        else { ArticleMap(query: filter, drag: drag, select: select) }
                        if !filter.isEmpty && !showAbout && !shown.contains(where: { page in
                            ReaderSearch.matches(page.title, query: filter) ||
                            page.chapters.contains { ReaderSearch.matches($0.title, query: filter) }
                        }) {
                            Button { drag.tap { runSearch() } } label: {
                                Text(Words.search).underline().foregroundStyle(Theme.red)
                                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                            }.accessibilityIdentifier("menu-full-search")
                        }
                    } else if let width {
                        let rem = MenuCardLook.rem(width)
                        actions(rem)
                        Text(Words.articles).font(Theme.serif(rem).lowercaseSmallCaps()).tracking(0.06 * rem).foregroundStyle(Theme.grey)
                            .accessibilityAddTraits(.isHeader).accessibilityIdentifier("menu-heading")
                            .padding(.top, 1.1 * rem).padding(.bottom, 0.55 * rem)
                        MenuCards(pages: pages, current: current, width: width, drag: drag, all: $all, select: select)
                    }
                    // Under what the typed words find.
                    VStack(alignment: .leading, spacing: 0) {
                        if !filter.isEmpty { row("am-site-map", "Full site map", id: "menu-map", foot: true, action: openMap) }
                        if showAbout { row("am-about", about, id: "menu-about", foot: true, action: openAbout) }
                    }.padding(.top, 14).padding(.bottom, 24)      // Load more stands clear of the screen's foot
                }.frame(maxWidth: .infinity, alignment: .leading).watchesDrags(drag)
            }.scrollDismissesKeyboard(.interactively)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
                .id("\(map) \(filter)")
        }.padding(.horizontal, 16).background(Theme.paper).roomForKeyboard().foregroundStyle(Theme.ink)
            .font(Theme.serif(17)).buttonStyle(.plain)
            .onAppear { focus = searching }
    }

    private func openMap() { focus = false; map = true; query = "" }
    private func openAbout() { select(Self.about) }
    private static let about = SiteURL.root.appendingPathComponent("about/about.html")
    /// No row leads to the page it is on. The site map has none of these rows: it takes their place in the Menu.
    private var onAbout: Bool { page.map(SiteURL.key) == SiteURL.key(Self.about) }

    /// What can be done, in the website's order, with Settings, which the app has of its own, at the end.
    private func actions(_ rem: CGFloat) -> some View {
        VStack(spacing: 0) {
            if let toTop { action("am-back-short", Words.topOfPage, id: "menu-top", rem, first: true, turned: 90, toTop) }
            if let contents { action("am-contents", Words.contents, id: "menu-contents", rem, first: toTop == nil, contents) }
            action("am-site-map", "Full site map", id: "menu-map", rem, first: toTop == nil && contents == nil, openMap)
            if !onAbout { action("am-about", "About Artificial Minds", id: "menu-about", rem, openAbout) }
            action("am-settings", Words.settings, id: "menu-settings", rem, last: true, settings)
        }.padding(.top, 0.2 * rem)
    }

    /// One of them, a row of the share panel at the website's size for its menu.
    private func action(_ icon: String, _ name: String, id: String, _ rem: CGFloat, first: Bool = false, last: Bool = false, turned: Double = 0,
                        _ run: @escaping () -> Void) -> some View {
        ShareRow(title: name, icon: icon, rem: rem, rule: !first, foot: last, size: 1, drop: 0.06, turned: turned, plays: plays[id] ?? 0) { _ in
            drag.tap { plays[id, default: 0] += 1; run() }
        }
            .accessibilityIdentifier(id)
    }

    /// A row with an icon: the way back from the site map, and, smaller and grey, what stands under the typed words' finds.
    private func row(_ icon: String, _ name: String, id: String, foot: Bool = false, action: @escaping () -> Void) -> some View {
        Button { drag.tap(action) } label: {
            HStack(spacing: foot ? 8 : 12) {
                InkIcon(icon, size: 20).opacity(0.62)
                Text(name).multilineTextAlignment(.leading)
            }
            .font(Theme.serif(foot ? 14 : 17)).foregroundStyle(foot ? Theme.grey : Theme.ink)
            .frame(maxWidth: foot ? nil : .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle())
        }.accessibilityLabel(name).accessibilityIdentifier(id)
    }
}

/// The titles and chapters that have the words typed in the Menu's field.
struct ArticleMap: View {
    @Environment(AppModel.self) private var model
    var query: String
    /// The list's drags: a finger that scrolls it opens nothing.
    var drag: DragGuard
    var select: (URL) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach((model.index?.pieces ?? []).filter { $0.status.isShown }) { page in
                let matches = page.chapters.filter { ReaderSearch.matches($0.title, query: query) }
                let all = ReaderSearch.matches(page.title, query: query)
                if all || !matches.isEmpty {
                    Button { drag.tap { select(page.url) } } label: {
                        Text(page.title).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle())
                    }
                    ForEach(all ? page.chapters : matches, id: \.id) { chapter in
                        Button {
                            var parts = URLComponents(url: page.url, resolvingAgainstBaseURL: false)
                            parts?.fragment = chapter.id
                            if let url = parts?.url { drag.tap { select(url) } }
                        } label: {
                            Text(chapter.title).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle())
                        }.padding(.leading, 18).foregroundStyle(Theme.inkSoft)
                    }
                    Divider()
                }
            }
        }.font(Theme.serif(17)).buttonStyle(.plain).multilineTextAlignment(.leading)
    }
}
