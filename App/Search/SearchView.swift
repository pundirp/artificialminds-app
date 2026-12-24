import SwiftUI
import AMCore

/// Search: one full-height sheet with one list. Before typing it is the whole site map; typing shrinks the same rows to
/// the articles, sections and sentences that match, and a tap opens the article at that place.
struct SearchView: View {
    @Environment(AppModel.self) private var model

    /// The largest text size of the field, its count and its note (hunt ui-matrix-5).
    static let headerCap = DynamicTypeSize.accessibility1

    var body: some View {
        @Bindable var model = model
        SearchContent(query: $model.searchQuery, submitted: $model.searchSubmitted)
        // A result's reader, experiment or picture comes up over the search, as it comes up over Latest (step 6, F1): the
        // search stays under it, and Back or Close shows it again. AppModel.go decides which presenter holds the screen.
        .fullScreenCover(isPresented: Binding(get: { model.readerIsOverSearch }, set: { if !$0 { model.readerPath = [] } }),
                         onDismiss: { model.dismissed(.reader); ReaderDismissal.run() }) {
            ReaderStack().environment(model)
        }
        .fullScreenCover(item: Binding(get: { model.coversOverSearch ? model.presentedExperiment : nil },
                                       set: { model.presentedExperiment = $0 }),
                         onDismiss: { model.dismissed(.experiment) }) { target in
            ExperimentScreen(pieceID: target.pieceID).environment(model)
        }
        .fullScreenCover(item: Binding(get: { model.coversOverSearch ? model.presentedPicture : nil },
                                       set: { model.presentedPicture = $0 }),
                         onDismiss: { model.dismissed(.picture) }) { target in
            PictureViewer(startID: target.pictureID).environment(model)
        }
    }
}

/// A menu over the reader shares the results UI but has its own query. Only the
/// original Search sheet hosts covers, even when that sheet is under this reader.
struct SearchContent: View {
    @Environment(AppModel.self) private var model
    @Binding var query: String
    @Binding var submitted: Bool
    var readerDestination: ((_ url: URL, _ galleryLine: String?, _ passage: Bool) -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var results: SearchResults = .empty
    @State private var resultsPosition = ScrollPosition()
    /// A finger that scrolls the list opens nothing in it.
    @State private var drag = DragGuard()
    @State private var expanded = Set<String>()
    @State private var homeLine: String?
    @State private var fieldFocused = false
    @State private var lens = LensGlance()
    @State private var glances = 0
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var width
    @ScaledMetric(relativeTo: .body) private var fieldHeight: CGFloat = 44

    var body: some View {
        let status = model.search == nil && query.count >= 2 ? SearchStatus.loading : results.status
        let items = self.items
        NavigationStack {
            VStack(spacing: 0) {
            header
            VStack(alignment: .leading, spacing: 0) {
                // The field and its note on paper, over the list: results pass cleanly under them, and no cut line of a
                // result shows above the field (blind A21).
                VStack(alignment: .leading, spacing: 0) {
                    field(status: status)
                    let note = SearchWords.note(status)
                    if !note.isEmpty {
                        Text(note).font(OutlineType.sentence.font).foregroundStyle(Theme.grey)
                            .fixedSize(horizontal: false, vertical: true)   // wraps whole at large sizes (A29)
                            .padding(.top, 12)
                            .accessibilityAddTraits(.updatesFrequently)
                    }
                }
                .padding(.bottom, 8)
                // At the largest sizes the field, its count and its note stop growing at the first accessibility size, so
                // with the keyboard up the results still begin above it on a small phone (hunt ui-matrix-5: at AX5 on
                // the SE the first result began at y 809 in a 667-point window). The results keep the reader's size.
                .dynamicTypeSize(...SearchView.headerCap)
                .background(Theme.paper)
                .zIndex(1)
                ScrollView {
                    // The site map's order and the search engine's matches (AMCore OutlineLayout); the rows are the ones
                    // an article's Contents has.
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(items) { row($0) }
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 44)
                    .padding(.horizontal, 4)
                    .watchesDrags(drag)
                }
                .scrollPosition($resultsPosition)
                .scrollDismissesKeyboard(.interactively)
                .clipped()
                .padding(.horizontal, -4)      // the band of a word at the edge is never cut
            }
            // A readable measure on a wide screen (blind A23: 150 characters a line on a phone on its side).
            .frame(maxWidth: 720)
            .padding(.horizontal, Layout.side)
            .padding(.top, 4)
            .frame(maxWidth: .infinity)
            }
            .background(Theme.paper)
            .roomForKeyboard()
            // Position and expanded groups belong to this query. Keep both on Back,
            // keyboard changes and later search passes for the same words.
            .onChange(of: query) {
                expanded.removeAll()
                resultsPosition.scrollTo(edge: .top)
            }
            // A catalog refresh can remove results while this sheet is open. Re-run even
            // a submitted query.
            .onChange(of: model.search.map(ObjectIdentifier.init)) {
                let q = String(query.prefix(SearchCap.characters))
                results = model.search?.searchForReader(q, pass: submitted ? .searchKey : .paused) ?? .empty
                _ = lens.looks(after: results.status)       // the catalog changed, the reader did nothing
            }
            // As the website: a quick pass while typing, a fuller one after a 400 ms pause. Search runs the
            // fuller one at once, so it never takes away results already on the screen (B13).
            .task(id: query) {
                // Return can arrive before this task starts or during its pause. In either case the
                // submitted search wins until the query changes, including a trip back from the reader.
                guard !Task.isCancelled else { return }
                // A pasted page is not a query: the first 200 characters are searched (review R-21).
                let q = String(query.prefix(SearchCap.characters))
                if submitted {
                    // Recreate the results on a new sheet. Return or Back may
                    // already have supplied them on this one.
                    if results == .empty {
                        results = model.search?.searchForReader(q, pass: .searchKey) ?? .empty
                    }
                    _ = lens.looks(after: results.status)
                    return
                }
                results = model.search?.searchForReader(q, pass: .typing) ?? .empty
                if results.status == .tooShort { _ = lens.looks(after: .tooShort) }      // cleared: it starts anew
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled, !submitted else { return }
                results = model.search?.searchForReader(q, pass: .paused) ?? .empty
                if lens.looks(after: results.status) { glances += 1 }
            }
            // VoiceOver says what was found a second and a half after the last letter, or after Search, so a slow
            // typist does not hear a count at each letter. The fuller pass above is done by then.
            .task(id: SpokenFor(query: query, submitted: submitted, ready: model.search != nil)) {
                try? await Task.sleep(for: .milliseconds(1500))
                // Search under an article is silent. The Menu's own search stands over that article and speaks.
                guard !Task.isCancelled, homeLine == nil, readerDestination != nil || !model.coverIsOverSearch else { return }
                Spoken.shared.say(SearchWords.spoken(results.status))
            }
            .task {
                try? await Task.sleep(for: .milliseconds(350))
                // Back from a result, the query is there and the list is what the reader came back to: no keyboard over it.
                if query.isEmpty { fieldFocused = true }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $homeLine) { homeIntroduction($0) }
        }
        .background { KeyCatcher(escape: {
            if homeLine != nil { homeLine = nil } else { dismiss() }
        }).frame(width: 1, height: 1).accessibilityHidden(true) }   // Escape (B-19)
        .modifier(SpokenTrace())
    }

    /// What was found is said once for each of these.
    private struct SpokenFor: Equatable { var query: String, submitted: Bool, ready: Bool }

    /// The title and Done, over the list and never on it, as Settings has them: on the folded Duo the system's bar slid
    /// away as the results scrolled, and Done with it (Duet's walk, item 14).
    private var header: some View {
        ZStack {
            Text(Words.search).accessibilityAddTraits(.isHeader)
            HStack {
                Spacer()
                Button { dismiss() } label: {
                    Text("Done").frame(minWidth: 44, minHeight: 44, alignment: .trailing).contentShape(Rectangle())
                }.buttonStyle(.plain)   // the mock's word
                    .keyboardShortcut(.cancelAction)                  // Escape closes search (B-19)
            }
        }
        .font(OutlineType.section.font).foregroundStyle(Theme.ink)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // as the tab screens' titles (review S-24)
        .frame(maxWidth: 720)      // Done ends where the field and the rules end, on a wide screen too
        .padding(.horizontal, CGFloat(Layout.side))
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
    }

    /// The whole site map, or the same rows with only those that match. A word the site does not have leaves the whole
    /// map, so it still leads to every article (the owner's finding 10).
    private var items: [OutlineItem] {
        guard let index = model.index else { return [] }
        let outline = SiteOutline(index: index)
        return results.groups.isEmpty ? OutlineLayout.map(outline) : OutlineLayout.matches(outline, results, expanded: expanded)
    }

    /// The field, with the count beside the words as on the website (grey) and Clear after it. At the
    /// accessibility sizes the count and Clear go on their own line under the field, so the typed words always have
    /// the field's whole width (blind A29: "136 RESULTS" filled the field and Clear broke into "C / LE").
    private func field(status: SearchStatus) -> some View {
        let count = SearchWords.count(status)
        let inside = typeSize < .xxLarge || (width == .regular && !typeSize.isAccessibilitySize)
        let box = HStack(spacing: 8) {
            LensIcon(size: 20, plays: glances)
            // The app's own UIKit field: SwiftUI's TextField cannot turn off the keyboard's shortcuts bar, whose
            // AutoFill chip showed under the empty field on the iPad (blind B-26). Return runs the full search and puts
            // the keyboard away, so the results have the screen (B-24, a phone or an iPad on its side).
            PlainSearchField(text: $query, focused: $fieldFocused, placeholder: SearchWords.placeholder,
                             label: SearchWords.label, onSubmit: {
                submitted = true
                results = model.search?.searchForReader(String(query.prefix(SearchCap.characters)), pass: .searchKey) ?? .empty
                if lens.looks(after: results.status) { glances += 1 }
                fieldFocused = false
            }, onEscape: { dismiss() })
            // A UIKit view takes all the height it is offered: the field is one line high, growing with the text size
            // (fix-shell run 1: the grey box stood 120 points tall on the Duo), up to the header's cap (body: 28 points
            // at accessibility1 against 17 at the standard size).
            .frame(height: max(44, min(fieldHeight, 44 * 28 / 17)))
            if inside { countAndClear(count) }
        }
        .padding(.leading, 12)
        .padding(.trailing, query.isEmpty || !inside ? 12 : 4)
        .frame(minHeight: 44)
        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.tint))
        return VStack(alignment: .trailing, spacing: 2) {
            box
            if !inside && (!count.isEmpty || !query.isEmpty) { countAndClear(count) }
        }
    }

    @ViewBuilder
    private func countAndClear(_ count: String) -> some View {
        HStack(spacing: 8) {
            if !count.isEmpty {
                Text(count)
                    .lineLimit(1)
                    .fixedSize()
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if !query.isEmpty {
                Button { query = ""; fieldFocused = true } label: {
                    Text(SearchWords.clear)
                        .fixedSize()
                        .padding(.horizontal, 8)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .font(OutlineType.sentence.font)
        .foregroundStyle(Theme.grey)
    }

    @ViewBuilder
    private func row(_ item: OutlineItem) -> some View {
        switch item.kind {
        case .rule:
            OutlineRule()
        case .label:
            OutlineLabel(text: item.text, spans: item.spans)
        case .article:
            Button { drag.tap { open(item) } } label: {
                OutlineArticleRow(number: item.number, title: item.text, spans: item.spans)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("search-group")
        case .section:
            Button { drag.tap { open(item) } } label: {
                OutlineSectionRow(number: item.number, title: item.text, spans: item.spans, nested: item.nested)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("search-section")
        case .sentence:
            Button { drag.tap { if let page = item.page, let line = item.line { openPage(page, line: line) } } } label: {
                OutlineSentenceRow(text: item.text, spans: item.spans, nested: item.nested, close: item.close)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("search-row")
        case .more:
            Button { drag.tap { expanded.insert(item.articleID) } } label: {
                Text(item.text)
                    .font(OutlineType.sentence.font)
                    .underline(color: Theme.hair)
                    .foregroundStyle(Theme.grey)
                    .padding(.vertical, OutlineType.sentence.pad)      // as the sentences over it, at every size
                    .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.leading, OutlineEdges(typeSize).sentence)
            .accessibilityIdentifier("search-more")
        }
    }

    // The model closes the search itself as it opens the result (AppModel.go: paper over the tabs while the sheet goes
    // and the reader comes). Step 4, F1: this view used to dismiss itself first, so by the time the model looked the
    // search was already closing, the paper was never laid, and the tab under the search showed for half a second.
    // `dismiss()` comes after, for a result the model does not open over the tabs.
    // Step 6, F1: a result that opens a screen opens it over this sheet, which stays (AppModel.coversOverSearch); the
    // keyboard goes first, so it does not stand over the reader.
    /// The keyboard goes now, before the screen over the search is presented. Put away a turn later (the field's own
    /// update), it was still up as the reader came, so UIKit gave it back to the field when the reader went: Back
    /// showed the keyboard rising over the results (step 7, S7-firstrun-01).
    private func putKeyboardAway() {
        guard !TestSwitch.old("S701") else { return }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    // Home can hide its introduction after dismissal or when a wide card needs the space.
    // Read the same copy here, with a way back to this query, without changing Home's state.
    private func homeIntroduction(_ line: String) -> some View {
        let copy = model.index?.home ?? .fallback
        let target = copy.intro.firstIndex { $0.contains(line) }
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(copy.heading)
                        .font(OutlineType.article.font)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(copy.intro.indices, id: \.self) { i in
                        MarkedText(copy.intro[i], place(of: line, in: copy.intro[i]))
                            .font(Theme.serif(17)).lineSpacing(4.5)
                            .foregroundStyle(Theme.inkSoft)
                            .id(i)
                    }
                }
                .frame(maxWidth: 720, alignment: .leading)
                .padding(.horizontal, Layout.side)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.paper)
            .ignoresSafeArea(.keyboard)        // no field here (KeyboardRoom)
            .onAppear {
                if let target { proxy.scrollTo(target, anchor: .center) }
            }
        }
        .toolbar(.visible, for: .navigationBar)
        .navigationTitle(Words.Tab.home)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .principal) { Text(Words.Tab.home).font(OutlineType.section.font).foregroundStyle(Theme.ink) } }
    }

    private func place(of line: String, in paragraph: String) -> [MatchSpan] {
        guard !line.isEmpty, let r = paragraph.range(of: line) else { return [] }
        let start = paragraph.unicodeScalars.distance(from: paragraph.startIndex, to: r.lowerBound)
        return [MatchSpan(start: start, end: start + line.unicodeScalars.count)]
    }

    private func showIntroduction(_ page: SearchPage, line: String) -> Bool {
        guard page.kind == "home", page.id == "index" else { return false }
        fieldFocused = false
        putKeyboardAway()
        homeLine = line
        return true
    }

    /// An article at its top, or a section at its place.
    private func open(_ item: OutlineItem) {
        guard let url = item.url else { return }
        fieldFocused = false
        putKeyboardAway()
        // The gallery opens its introduction for a line of it.
        let story = item.isStory ? Self.storyLine : nil
        if let readerDestination { readerDestination(url, story, story != nil); return }
        model.readerReturn = .search
        if TestSwitch.old("F1") { dismiss() }
        if let story { model.openResult(url, galleryLine: story) } else { model.open(url) }
        if model.showSearch && !model.coverIsOverSearch { dismiss() }
    }

    /// The first line of the gallery's introduction.
    private static let storyLine: String? = {
        guard let file = Bundle.main.url(forResource: "stillpoint-intro", withExtension: "json", subdirectory: "Starter"),
              let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(JSONValue.self, from: data)["kicker"]?.string
    }()

    private func openPage(_ page: SearchPage, line: SearchLine) {
        if showIntroduction(page, line: line.text) { return }
        fieldFocused = false
        putKeyboardAway()
        if readerDestination == nil {
            model.readerReturn = .search
            if TestSwitch.old("F1") { dismiss() }
        }
        defer { if readerDestination == nil && model.showSearch && !model.coverIsOverSearch { dismiss() } }
        guard var c = URLComponents(url: page.url, resolvingAgainstBaseURL: true) else { return }
        // The website's link is already percent-encoded: set it as such, or "%20" becomes "%2520" (sitting 8).
        var f = line.isHeading ? line.headingID ?? line.fragment : line.fragment
        // A line whose link is an element id only, or nothing (the site's index gives many): the reader is also given
        // the line's first words, so it opens at the sentence and marks it (sweep D2-10).
        // The words keep their punctuation (a comma is part of the match: sweep D3), every sign encoded; the id, or
        // else the line's chapter, tells the reader which block to look in, and where to land if the words are not
        // found there (sweep D3: one-word lines landed on the word's first use).
        // Picture captions already point to the viewer by ID. A text directive would obscure that ID.
        let pictureID = page.kind == "pictures" && !f.isEmpty
        if !pictureID && !line.isHeading && !f.contains(":~:text=") {
            if f.isEmpty, let ch = line.chapterFragment, !ch.contains(":~:") { f = ch }
            let words = line.text.split(whereSeparator: { $0.isWhitespace }).prefix(8).map(String.init)
            let enc = words.compactMap { $0.addingPercentEncoding(withAllowedCharacters: .alphanumerics) }.joined(separator: "%20")
            if !enc.isEmpty { f += ":~:text=" + enc }
        }
        var ok = CharacterSet.urlFragmentAllowed; ok.insert("%")
        if f.unicodeScalars.allSatisfy({ ok.contains($0) }) { c.percentEncodedFragment = f } else { c.fragment = f }
        if let u = c.url {
            // The native gallery has no web text-fragment handler. Carry the matching introduction line.
            let galleryLine = page.id == "stillpoint" ? line.text : nil
            if let readerDestination { readerDestination(u, galleryLine, true) }
            else { model.openResult(u, galleryLine: galleryLine) }
        }
    }
}

/// The search field as a UITextField with no shortcuts bar (no AutoFill chip), no capitals, no corrections, the house
/// serif at the sections' 17 points, Return labelled Search.
struct PlainSearchField: UIViewRepresentable {
    @Binding var text: String
    @Binding var focused: Bool
    var placeholder: String
    var label: String
    var onSubmit: () -> Void
    /// Escape while the field has the keys closes search.
    var onEscape: () -> Void = {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextField {
        let f = EscapeField()
        f.onEscape = { [weak coordinator = context.coordinator] in coordinator?.parent.onEscape() }
        f.delegate = context.coordinator
        context.coordinator.size = PlainSearchField.category(context.environment.dynamicTypeSize)
        f.font = PlainSearchField.font(context.coordinator.size)
        f.adjustsFontForContentSizeCategory = false   // set from SwiftUI's size in updateUIView
        f.textColor = UIColor(Theme.ink)
        f.tintColor = UIColor(Theme.ink)
        f.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: UIColor(Theme.grey)])
        f.returnKeyType = .search
        f.autocapitalizationType = .none
        f.autocorrectionType = .no
        f.spellCheckingType = .no
        f.smartQuotesType = .no
        f.smartDashesType = .no
        f.textContentType = nil
        f.inputAssistantItem.leadingBarButtonGroups = []
        f.inputAssistantItem.trailingBarButtonGroups = []
        f.accessibilityLabel = label
        f.accessibilityIdentifier = "search-field"
        f.setContentHuggingPriority(.defaultLow, for: .horizontal)
        f.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        f.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        return f
    }

    func updateUIView(_ f: UITextField, context: Context) {
        context.coordinator.parent = self
        // The size SwiftUI gives this field (capped with the header, hunt ui-matrix-5), not the system's own.
        let size = PlainSearchField.category(context.environment.dynamicTypeSize)
        if size != context.coordinator.size {
            context.coordinator.size = size
            f.font = PlainSearchField.font(size)
        }
        if f.text != text { f.text = text }
        let want = focused
        if want && !f.isFirstResponder && f.window != nil {
            DispatchQueue.main.async { f.becomeFirstResponder() }
        } else if !want && f.isFirstResponder {
            DispatchQueue.main.async { f.resignFirstResponder() }
        }
    }

    /// The house serif at 17 points, scaled as body text at this size.
    static func font(_ size: UIContentSizeCategory) -> UIFont {
        UIFontMetrics(forTextStyle: .body).scaledFont(for: UIFont(name: "Iowan Old Style", size: 17) ?? .systemFont(ofSize: 17),
                                                      compatibleWith: UITraitCollection(preferredContentSizeCategory: size))
    }

    static func category(_ size: DynamicTypeSize) -> UIContentSizeCategory {
        switch size {
        case .xSmall: .extraSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .extraLarge
        case .xxLarge: .extraExtraLarge
        case .xxxLarge: .extraExtraExtraLarge
        case .accessibility1: .accessibilityMedium
        case .accessibility2: .accessibilityLarge
        case .accessibility3: .accessibilityExtraLarge
        case .accessibility4: .accessibilityExtraExtraLarge
        case .accessibility5: .accessibilityExtraExtraExtraLarge
        @unknown default: .large
        }
    }

    @MainActor
    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: PlainSearchField
        var size: UIContentSizeCategory = .large
        init(_ parent: PlainSearchField) { self.parent = parent }

        @objc func changed(_ f: UITextField) { parent.text = f.text ?? "" }

        func textFieldDidBeginEditing(_ f: UITextField) { if !parent.focused { parent.focused = true } }
        func textFieldDidEndEditing(_ f: UITextField) { if parent.focused { parent.focused = false } }

        /// The field holds what is searched: the first 200 characters (review R-21), so a longer paste is cut in the
        /// field too, never searched in part while all of it shows (blind C retest R2-C-09).
        func textField(_ f: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            let now = f.text ?? ""
            guard let r = Range(range, in: now) else { return true }
            let next = now.replacingCharacters(in: r, with: string)
            if next.count <= SearchCap.characters { return true }
            f.text = String(next.prefix(SearchCap.characters))
            parent.text = f.text ?? ""
            return false
        }

        func textFieldShouldReturn(_ f: UITextField) -> Bool {
            parent.onSubmit()
            f.resignFirstResponder()
            return false
        }
    }
}

/// The search field answers Escape itself, since it holds the keys while the reader types.
final class EscapeField: UITextField {
    var onEscape: () -> Void = {}
    override var keyCommands: [UIKeyCommand]? {
        let c = UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(escapePressed))
        c.wantsPriorityOverSystemBehavior = true
        return (super.keyCommands ?? []) + [c]
    }
    private var lastEscape: CFTimeInterval = 0
    @objc private func escapePressed() { lastEscape = CACurrentMediaTime(); onEscape() }
    /// The press itself, should the key command not be matched (as the key catcher does; B-19).
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if let key = presses.first?.key, key.keyCode == .keyboardEscape {
            #if DEBUG
            KeyCatcher.KeyView.report?("key arrived in the search field: escape")
            #endif
            DispatchQueue.main.async { [weak self] in
                guard let self, CACurrentMediaTime() - self.lastEscape > 0.25 else { return }
                self.lastEscape = CACurrentMediaTime(); self.onEscape()
            }
            return
        }
        super.pressesBegan(presses, with: event)
    }
}

/// How much of a query is searched and kept in the field (review R-21).
enum SearchCap { static let characters = 200 }
