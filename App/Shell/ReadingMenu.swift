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
        Button { model.goHome() } label: {
            Image("am-logo").renderingMode(.template).resizable().aspectRatio(contentMode: .fit)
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
    var body: some View {
        HStack(spacing: 0) {
            Button(action: action) {
                InkIcon("am-chevron-left", size: 20).frame(width: 44, height: 44, alignment: atMargin ? .leading : .center).contentShape(Rectangle())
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
    var piece: Piece? = nil
    var url: URL? = SiteURL.root
    @State private var menu = false
    @State private var settings = false
    @State private var afterClose: (() -> Void)?
    @State private var searching = false

    var body: some View {
        HStack(spacing: 0) {
            if let back, arrow { BarBack(action: back) }
            BarLogo(label: back == nil ? Words.appName : Words.Tab.home, identifier: back == nil ? "bar-title" : "reader-home")
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // the logo stays a label at the largest text
                .padding(.leading, back == nil ? 0 : arrow ? 12 : 14)        // the same 16 points from the edge as on the tabs
                .frame(maxWidth: .infinity, alignment: .leading)
            if let contents { icon("am-contents", Words.contents, contents) }
            else {
                icon("am-search", Words.search) {
                    if back == nil { model.showSearch = true }
                    else { searching = true; menu = true }
                }.keyboardShortcut("f", modifiers: .command)
            }
            // The website's share panel, on the tabs too: the website's front page has one.
            if let url { ShareIcon(piece: piece, url: url).frame(width: 44, height: 44) }
            icon("am-menu", "Menu") { searching = false; menu = true }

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
            ReadingMenu(current: piece?.id, searching: searching, overReader: back != nil, submit: { query in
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
            }, toTop: {
                afterClose = { ReaderTop.scroll() }
                menu = false
            }, select: { destination in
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

    private func icon(_ name: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            InkIcon(name, size: 20).frame(width: 44, height: 44).contentShape(Rectangle())
        }.accessibilityLabel(Text(label))
    }
}

/// The Menu (the owner, 22 and 23 December 2026): Search with Settings and Close beside it, Back to top over an article,
/// then the twelve articles as the website's cards, then the site map and About in one line, as on the website.
private struct ReadingMenu: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var current: String?
    var searching: Bool
    var overReader: Bool
    var submit: (String) -> Void
    var destination: (URL, String?, Bool) -> Void
    var settings: () -> Void
    var toTop: () -> Void
    var select: (URL) -> Void
    @State private var query = ""
    @State private var map = false
    @State private var resultsVisible = false
    @State private var submitted = false
    @FocusState private var focus: Bool
    @State private var drag = DragGuard()
    /// The list's size and the foot of the open article's card in it, for the one scroll to that card as the Menu opens.
    @State private var list: CGSize?
    @State private var currentFoot: CGFloat?
    @State private var placed = false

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
        // The whole site map has About among its own rows.
        let showAbout = filter.isEmpty ? !map : ReaderSearch.matches(about, query: filter)
        return VStack(spacing: 0) {
            HStack {
                InkIcon("am-search", size: 20)
                TextField(Words.search, text: $query).frame(minHeight: 44).focused($focus).submitLabel(.search)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .onSubmit { runSearch() }
                Button(action: settings) {
                    InkIcon("am-settings", size: 20).opacity(0.7).frame(width: 44, height: 44).contentShape(Rectangle())
                }.accessibilityLabel(Words.settings).accessibilityIdentifier("menu-settings")
                Button { dismiss() } label: {
                    InkIcon("am-close", size: 20).foregroundStyle(Theme.red).frame(width: 44, height: 44).contentShape(Rectangle())
                }.accessibilityLabel(Words.close)
            }.padding(.top, 12)
            // Over the list, not in it: the list opens at the open article's card, and this one stays in view.
            if overReader { row("am-back-short", Words.backToTop, id: "menu-top", turned: 90, action: toTop) }
            ScrollViewReader { proxy in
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
                    } else if let list {
                        MenuCards(pages: pages, current: current, width: list.width, drag: drag,
                                  currentFoot: { if !placed { currentFoot = $0 } }, select: select).padding(.top, 8)
                    }
                    let mapLink = { row("am-site-map", "Full site map", id: "menu-map", foot: true) { focus = false; map = true; query = "" } }
                    let aboutLink = { row("am-about", about, id: "menu-about", foot: true) { select(SiteURL.root.appendingPathComponent("about/about.html")) } }
                    Group {
                        if !map && filter.isEmpty {
                            // In one line, and one under the other where the text is too large for that.
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 24) { mapLink(); aboutLink() }.fixedSize()
                                VStack(alignment: .leading, spacing: 0) { mapLink(); aboutLink() }
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 0) {
                                if !filter.isEmpty { mapLink() }
                                if showAbout { aboutLink() }
                            }
                        }
                    }.padding(.vertical, 14)
                }.frame(maxWidth: .infinity, alignment: .leading).watchesDrags(drag)
            }.scrollDismissesKeyboard(.interactively)
                .coordinateSpace(.named("menu-list"))
                .onGeometryChange(for: CGSize.self) { $0.size } action: { list = $0; showCurrent(proxy) }
                .onChange(of: currentFoot) { showCurrent(proxy) }
                .id("\(map) \(filter)")
            }
        }.padding(.horizontal, 16).background(Theme.paper).roomForKeyboard().foregroundStyle(Theme.ink)
            .font(Theme.serif(17)).buttonStyle(.plain)
            .onAppear { focus = searching }
    }

    /// Once, as the Menu opens: the open article's card comes into view where the first screen does not reach it.
    private func showCurrent(_ proxy: ScrollViewProxy) {
        guard !placed, let current, let list, let currentFoot, list.height > 0 else { return }
        placed = true
        if currentFoot > list.height { proxy.scrollTo(current, anchor: .center) }
    }

    /// A row with an icon: Back to top, and at the foot, smaller and grey as on the website, Full site map and About.
    private func row(_ icon: String, _ name: String, id: String, turned: Double = 0, foot: Bool = false, action: @escaping () -> Void) -> some View {
        Button { drag.tap(action) } label: {
            HStack(spacing: foot ? 8 : 12) {
                InkIcon(icon, size: 20).rotationEffect(.degrees(turned)).opacity(0.62)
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
