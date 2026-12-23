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

/// The Menu (the owner, 22 December 2026): Search with Settings and Close beside it, Back to top over an article, then
/// the twelve articles as plain rows, then the site map and About.
private struct ReadingMenu: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var size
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
    /// The list's height and the foot of the open article's row in it, for the one scroll to that row as the Menu opens.
    @State private var listHeight: CGFloat?
    @State private var currentFoot: CGFloat?
    @State private var placed = false
    /// The numbers' column, wider as the text grows.
    @ScaledMetric(relativeTo: .body) private var numberWidth: CGFloat = 26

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
            // Over the list, not in it: the list opens at the open article's row, and this one stays in view.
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
                    } else {
                        Text(Words.articles).font(Theme.serif(15, relativeTo: .footnote)).foregroundStyle(Theme.grey)
                            .padding(.top, 8).padding(.bottom, 6)
                            .accessibilityAddTraits(.isHeader).accessibilityIdentifier("menu-heading")
                        ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                            article(page, index + 1)
                        }
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        if !map || !filter.isEmpty {
                            row("am-site-map", "Full site map", id: "menu-map") { focus = false; map = true; query = "" }
                        }
                        if showAbout {
                            row("am-about", about, id: "menu-about") { select(SiteURL.root.appendingPathComponent("about/about.html")) }
                        }
                    }.padding(.vertical, 14)
                }.frame(maxWidth: .infinity, alignment: .leading).watchesDrags(drag)
            }.scrollDismissesKeyboard(.interactively)
                .coordinateSpace(.named("menu-list"))
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { listHeight = $0; showCurrent(proxy) }
                .onChange(of: currentFoot) { showCurrent(proxy) }
                .id("\(map) \(filter)")
            }
        }.padding(.horizontal, 16).background(Theme.paper).foregroundStyle(Theme.ink)
            .font(Theme.serif(17)).buttonStyle(.plain)
            .onAppear { focus = searching }
    }

    /// Once, as the Menu opens: the open article's row comes into view where the first screen does not reach it.
    private func showCurrent(_ proxy: ScrollViewProxy) {
        guard !placed, let current, let listHeight, let currentFoot, listHeight > 0 else { return }
        placed = true
        if currentFoot > listHeight { proxy.scrollTo(current, anchor: .center) }
    }

    /// A row with an icon: Back to top, Full site map, About.
    private func row(_ icon: String, _ name: String, id: String, turned: Double = 0, action: @escaping () -> Void) -> some View {
        Button { drag.tap(action) } label: {
            HStack(spacing: 12) {
                InkIcon(icon, size: 20).rotationEffect(.degrees(turned)).opacity(0.62)
                Text(name).multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle())
        }.accessibilityLabel(name).accessibilityIdentifier(id)
    }

    /// One article: its drawing on the paper, its number and its title. The open one has a black number, where the
    /// others are grey, and a small dot at the right.
    private func article(_ page: Piece, _ number: Int) -> some View {
        let active = current == page.id
        let count = Text(String(number)).font(Theme.serif(20).monospacedDigit()).foregroundStyle(active ? Theme.ink : Theme.grey)
        let title = Text(page.title).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        let dot = Circle().fill(Theme.ink).frame(width: 9, height: 9).padding(.trailing, 4).accessibilityHidden(true)
        return Button { drag.tap { select(page.url) } } label: {
            Group {
                if size.isAccessibilitySize {
                    // The number over the title, which then has the row's whole width: beside it, "Transformer" broke.
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 12) { count; Spacer(minLength: 0); if active { dot } }
                        title
                    }
                } else {
                    HStack(spacing: 12) {
                        Group {
                            if let picture = page.listPicture {
                                StoredImage(url: picture.url, tint: .clear, contentMode: .fit, alt: "")
                            } else {
                                Color.clear
                            }
                        }.frame(width: 96, height: 64)
                        count.frame(minWidth: numberWidth, alignment: .trailing)
                        title
                        if active { dot }
                    }
                }
            }.padding(.vertical, 6).frame(minHeight: size.isAccessibilitySize ? 44 : 76).contentShape(Rectangle())
        }
        .accessibilityLabel(Text("\(number), \(page.title)"))
        .accessibilityAddTraits(active ? .isSelected : []).accessibilityIdentifier("tile-" + page.id)
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("menu-list")).maxY } action: { if active { currentFoot = $0 } }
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
