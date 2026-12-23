import SwiftUI
import AMCore

/// The website's logo, the name drawn (its `#am-logo`), and the one way Home from every bar: one tap closes whatever is
/// over the tabs and shows Home with every card closed (AppModel.goHome). It stands alone, with no arrow (the owner,
/// 22 December 2026).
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

struct ReadingBar: View {
    @Environment(AppModel.self) private var model
    /// Set over the tabs, in the reader. The bar draws no Back: the edge swipe, Escape and VoiceOver's scrub use the
    /// reader's own, and the Mac's menu command uses this one.
    var back: (() -> Void)? = nil
    var contents: (() -> Void)? = nil
    var piece: Piece? = nil
    var url: URL? = SiteURL.root
    @State private var menu = false
    @State private var settings = false
    @State private var anchor = CGRect.zero
    @State private var afterClose: (() -> Void)?
    @State private var searching = false

    var body: some View {
        HStack(spacing: 0) {
            BarLogo(label: back == nil ? Words.appName : Words.Tab.home, identifier: back == nil ? "bar-title" : "reader-home")
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // the logo stays a label at the largest text
                .padding(.leading, back == nil ? 0 : 14)        // the same 16 points from the edge as on the tabs
                .frame(maxWidth: .infinity, alignment: .leading)
            if let contents { icon("am-contents", Words.contents, contents) }
            else {
                icon("am-search", Words.search) {
                    if back == nil { model.showSearch = true }
                    else { searching = true; menu = true }
                }.keyboardShortcut("f", modifiers: .command)
            }
            if let url {
                // In the reader, the website's choices as a menu (the owner, 22 December 2026). On the tabs, the system's sheet.
                if back != nil {
                    ShareMenuIcon(heading: piece?.kind == .essay || piece?.kind == .gallery ? Words.shareArticle : "") {
                        ShareTarget.make(model, url: url, title: piece?.title ?? model.coverPlan.title(for: url) ?? Words.appName,
                                         picture: piece?.listPicture?.url)
                    }.frame(width: 44, height: 44)
                } else { icon("am-share", Words.share) {
                    ShareSheet.present(ShareTarget.make(model, url: url, title: piece?.title ?? model.coverPlan.title(for: url) ?? Words.appName,
                                                        picture: piece?.listPicture?.url), anchor: anchor)
                }.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { anchor = $0 } }
            }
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
    var select: (URL) -> Void
    @State private var query = ""
    @State private var map = false
    @State private var resultsVisible = false
    @State private var submitted = false
    @FocusState private var focus: Bool
    @State private var drag = DragGuard()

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
        let showAbout = filter.isEmpty || ReaderSearch.matches(about, query: filter)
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
            // Side by side where both names fit on one line, else one under the other: at the largest text "Settings"
            // broke into "Setting / s" (Duet's item 13).
            ViewThatFits(in: .horizontal) {
                HStack {
                    mapButton(filter).fixedSize()
                    Spacer(minLength: 16)
                    settingsButton.fixedSize()
                }
                VStack(alignment: .leading, spacing: 0) {
                    mapButton(filter)
                    settingsButton
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.frame(minHeight: 44)
            Divider()
            ScrollView {
                if map || !filter.isEmpty {
                    ArticleMap(query: filter, drag: drag, select: select).watchesDrags(drag)
                    if !showAbout && !shown.contains(where: { page in
                        ReaderSearch.matches(page.title, query: filter) ||
                        page.chapters.contains { ReaderSearch.matches($0.title, query: filter) }
                    }) {
                        Button { drag.tap { runSearch() } } label: {
                            Text(Words.search).underline().foregroundStyle(Theme.red)
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        }.accessibilityIdentifier("menu-full-search")
                    }
                } else {
                    LazyVGrid(columns: size.isAccessibilitySize ? [GridItem(.flexible())] : [GridItem(.adaptive(minimum: 134), spacing: 12)], spacing: 12) {
                        ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                            tile(page, index + 1)
                        }
                    }.padding(.vertical, 14).watchesDrags(drag)
                }
                if showAbout {
                    Button { drag.tap { select(SiteURL.root.appendingPathComponent("about/about.html")) } } label: {
                        Text(about).frame(minHeight: 44).contentShape(Rectangle())
                    }
                }
            }.scrollDismissesKeyboard(.interactively)
                .id(filter)
        }.padding(.horizontal, 16).background(Theme.paper).foregroundStyle(Theme.ink)
            .font(Theme.serif(17)).buttonStyle(.plain)
            .onAppear { focus = searching }
    }

    private func mapButton(_ filter: String) -> some View {
        Button {
            focus = false
            map = filter.isEmpty ? !map : true
            query = ""
        } label: {
            Text("Full site map").lineLimit(1).minimumScaleFactor(0.6)
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }.accessibilityAddTraits(map && filter.isEmpty ? .isSelected : [])
    }

    private var settingsButton: some View {
        Button(action: settings) {
            Text(Words.settings).lineLimit(1).minimumScaleFactor(0.6)
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
    }

    private func tile(_ page: Piece, _ number: Int) -> some View {
        let active = current == page.id
        return Button { drag.tap { select(page.url) } } label: {
            VStack(alignment: .leading, spacing: 10) {
                if let picture = page.listPicture {
                    // Some drawings have clear paper and some a white sheet. Multiplied, both take the box's tint, so
                    // no box shows a white sheet between two bars of pink (Duet's B18).
                    StoredImage(url: picture.url, tint: .clear, contentMode: .fit, alt: "").blendMode(.multiply)
                        .frame(maxWidth: .infinity).frame(height: 92).background(Theme.red.opacity(0.045))
                        .compositingGroup()
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(String(number)).font(Theme.serif(25)).underline(active)
                        .foregroundStyle(active ? Theme.red : Theme.ink)
                    Text(page.title).fixedSize(horizontal: false, vertical: true)
                }
            }.padding(10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.hair))
                .contentShape(Rectangle())
        }.accessibilityAddTraits(active ? .isSelected : []).accessibilityIdentifier("tile-" + page.id)
    }
}

struct ArticleMap: View {
    @Environment(AppModel.self) private var model
    var query: String
    /// The list's drags: a finger that scrolls it opens nothing.
    var drag: DragGuard
    var select: (URL) -> Void
    @State private var expanded = Set<String>()
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach((model.index?.pieces ?? []).filter { $0.status.isShown }) { page in
                let matches = page.chapters.filter { ReaderSearch.matches($0.title, query: query) }
                let all = query.isEmpty || ReaderSearch.matches(page.title, query: query)
                if all || !matches.isEmpty {
                    HStack {
                        Button { drag.tap { select(page.url) } } label: {
                            Text(page.title).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle())
                        }
                        if !page.chapters.isEmpty && query.isEmpty {
                            Button {
                                drag.tap { if !expanded.insert(page.id).inserted { expanded.remove(page.id) } }
                            } label: {
                                Image(systemName: expanded.contains(page.id) ? "chevron.up" : "chevron.down").frame(width: 44, height: 44).contentShape(Rectangle())
                            }.accessibilityLabel(Text(Words.contents + ", " + page.title))
                        }
                    }
                    if expanded.contains(page.id) || !query.isEmpty {
                        ForEach(all ? page.chapters : matches, id: \.id) { chapter in
                            Button {
                                var parts = URLComponents(url: page.url, resolvingAgainstBaseURL: false)
                                parts?.fragment = chapter.id
                                if let url = parts?.url { drag.tap { select(url) } }
                            } label: {
                                Text(chapter.title).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle())
                            }.padding(.leading, 18).foregroundStyle(Theme.inkSoft)
                        }
                    }
                    Divider()
                }
            }
        }.font(Theme.serif(17)).buttonStyle(.plain).multilineTextAlignment(.leading)
    }
}
