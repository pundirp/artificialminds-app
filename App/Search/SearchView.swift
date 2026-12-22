import SwiftUI
import AMCore

/// Search: one full-height sheet; results grouped by piece, the matched words marked, a tap opens
/// the piece at that sentence (technical design, section 9).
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
    /// The reader's last drag of the list. A plain box: noting it draws nothing.
    private final class Drag { var held = false; var moved: CFTimeInterval = 0; var ended: CFTimeInterval = 0 }
    @State private var drag = Drag()
    /// Runs a row's tap, unless the finger was scrolling. A finger that rested a tenth of a second on a row and then
    /// scrolled the list still opened that row as it lifted (iPhone SE, run 51003513664).
    private func tap(_ action: () -> Void) {
        // VoiceOver and Switch Control press a row with no finger on it, also just after they scrolled the list.
        if !UIAccessibility.isVoiceOverRunning && !UIAccessibility.isSwitchControlRunning {
            let now = CACurrentMediaTime()
            if (drag.held && now - drag.moved < 2) || now - drag.ended < 0.15 { return }
        }
        action()
    }
    @State private var expanded = Set<URL>()
    @State private var homeLine: String?
    @State private var fieldFocused = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var fieldHeight: CGFloat = 44

    /// The column the project number hangs in (search.js `--hang`), and the gap after it.
    private let hang: CGFloat = 34
    private let gap: CGFloat = 10

    var body: some View {
        let status = model.search == nil && query.count >= 2 ? SearchStatus.loading : results.status
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                // The field and its note on paper, over the list: results pass cleanly under them, and no cut line of a
                // result shows above the field (blind A21).
                VStack(alignment: .leading, spacing: 0) {
                    field(status: status)
                    let note = SearchWords.note(status)
                    if !note.isEmpty {
                        Text(note).font(Theme.serif(15, relativeTo: .subheadline)).foregroundStyle(Theme.grey)
                            .fixedSize(horizontal: false, vertical: true)   // wraps whole at large sizes (A29)
                            .padding(.top, 8)
                            .accessibilityAddTraits(.updatesFrequently)
                    }
                }
                .padding(.bottom, 4)
                // At the largest sizes the field, its count and its note stop growing at the first accessibility size, so
                // with the keyboard up the results still begin above it on a small phone (hunt ui-matrix-5: at AX5 on
                // the SE the first result began at y 809 in a 667-point window). The results keep the reader's size.
                .dynamicTypeSize(...SearchView.headerCap)
                .background(Theme.paper)
                .zIndex(1)
                ScrollView {
                    // The website's concordance at a phone's width (search.js, 10 December 2026): the article's title
                    // with its project number, the context in small capitals, then each matching line, its chapter
                    // in small capitals once over a run of lines, the matched words in bold. Grouping and order are
                    // the website's (AMCore SearchEngine), the rows are SearchLayout's.
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ArticleMap(query: mapQuery) { url in
                            tap {
                                fieldFocused = false
                                putKeyboardAway()
                                if let readerDestination { readerDestination(url, nil, false); return }
                                model.readerReturn = .search
                                model.open(url)
                            }
                        }
                        ForEach(Array(results.groups.enumerated()), id: \.offset) { i, g in
                            group(g, first: i == 0)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .scrollPosition($resultsPosition)
                .scrollDismissesKeyboard(.interactively)
                .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y }) { _, _ in drag.moved = CACurrentMediaTime() }
                .onScrollPhaseChange { old, new in
                    drag.held = new == .interacting
                    if old == .interacting { drag.ended = CACurrentMediaTime() }
                }
                .clipped()
            }
            // A readable measure on a wide screen (blind A23: 150 characters a line on a phone on its side).
            .frame(maxWidth: 720)
            .padding(.horizontal, Layout.side)
            .padding(.top, 8)
            .frame(maxWidth: .infinity)
            .background(Theme.paper)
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
                    return
                }
                results = model.search?.searchForReader(q, pass: .typing) ?? .empty
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled, !submitted else { return }
                results = model.search?.searchForReader(q, pass: .paused) ?? .empty
            }
            .task {
                try? await Task.sleep(for: .milliseconds(350))
                // Back from a result, the query is there and the list is what the reader came back to: no keyboard over it.
                if query.isEmpty { fieldFocused = true }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    SmallCapsLabel(text: Words.search, color: Theme.ink)
                        .font(Theme.serif(17, relativeTo: .headline).lowercaseSmallCaps())
                        .accessibilityAddTraits(.isHeader)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // as the tab screens' titles (review S-24)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Text("Done").fontWeight(.semibold).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }.buttonStyle(.plain)   // the mock's word
                        .keyboardShortcut(.cancelAction)                  // Escape closes search (B-19)
                }
                .sharedBackgroundVisibility(.hidden)   // bare, as the tab screens' bar items (B-14)
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $homeLine) { homeIntroduction($0) }
        }
        .background { KeyCatcher(escape: {
            if homeLine != nil { homeLine = nil } else { dismiss() }
        }).frame(width: 1, height: 1).accessibilityHidden(true) }   // Escape (B-19)
    }

    /// The query for the list of pieces: every piece when neither the search nor a title has these words.
    private var mapQuery: String {
        let titles = (model.index?.pieces ?? []).filter { $0.status.isShown }.flatMap { [$0.title] + $0.chapters.map(\.title) }
        return ReaderSearch.mapQuery(query, titles: titles, hasResults: !results.groups.isEmpty)
    }

    /// The field, with the count beside the words as on the website (small capitals, grey) and Clear after it. At the
    /// accessibility sizes the count and Clear go on their own line under the field, so the typed words always have
    /// the field's whole width (blind A29: "136 RESULTS" filled the field and Clear broke into "C / LE").
    private func field(status: SearchStatus) -> some View {
        let count = SearchWords.count(status)
        let inside = !typeSize.isAccessibilitySize
        let box = HStack(spacing: 8) {
            InkIcon("am-search", size: 22).foregroundStyle(Theme.grey).accessibilityHidden(true)
            // The app's own UIKit field: SwiftUI's TextField cannot turn off the keyboard's shortcuts bar, whose
            // AutoFill chip showed under the empty field on the iPad (blind B-26). Return runs the full search and puts
            // the keyboard away, so the results have the screen (B-24, a phone or an iPad on its side).
            PlainSearchField(text: $query, focused: $fieldFocused, placeholder: SearchWords.placeholder,
                             label: SearchWords.label, onSubmit: {
                submitted = true
                results = model.search?.searchForReader(String(query.prefix(SearchCap.characters)), pass: .searchKey) ?? .empty
                fieldFocused = false
            }, onEscape: { dismiss() })
            // A UIKit view takes all the height it is offered: the field is one line high, growing with the text size
            // (fix-shell run 1: the grey box stood 120 points tall on the Duo), up to the header's cap (body: 28 points
            // at accessibility1 against 17 at the standard size).
            .frame(height: max(44, min(fieldHeight, 44 * 28 / 17)))
            if inside { countAndClear(count) }
        }
        .padding(.leading, 12)
        .padding(.trailing, query.isEmpty || !inside ? 12 : 6)
        .frame(minHeight: 48)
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
                    .font(Theme.serif(15, relativeTo: .subheadline).lowercaseSmallCaps())
                    .tracking(0.6)
                    .foregroundStyle(Theme.grey)
                    .lineLimit(1)
                    .fixedSize()
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if !count.isEmpty && !query.isEmpty {
                // The count and Clear read as two things, not "8 RESULTS CLEAR" in one run (blind C-16).
                Rectangle().fill(Theme.hair).frame(width: 1, height: 18).padding(.horizontal, 2).accessibilityHidden(true)
            }
            if !query.isEmpty {
                Button { query = ""; fieldFocused = true } label: {
                    Text(SearchWords.clear)
                        .font(Theme.serif(15, relativeTo: .subheadline).lowercaseSmallCaps())
                        .tracking(0.6)
                        .foregroundStyle(Theme.grey)
                        .fixedSize()
                        .padding(.horizontal, 4)          // never against the field's edge (blind C retest R2-C-05)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// One article: the number large in its hanging column, the title beside it, then its rows.
    private func group(_ g: SearchGroup, first: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { tap { openPage(g.page, fragment: nil) } } label: {
                HStack(alignment: .firstTextBaseline, spacing: gap) {
                    Text(g.page.number)
                        .font(Theme.serif(22, relativeTo: .title3))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: hang, alignment: .trailing)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(marked(g.page.title, g.titleSpans))
                            .font(Theme.serif(22, relativeTo: .title3))
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.leading)
                        if !g.page.context.isEmpty {
                            Text(marked(g.page.context, g.contextSpans))
                                .font(Theme.serif(14, relativeTo: .footnote).lowercaseSmallCaps())
                                .tracking(0.6)
                                .foregroundStyle(Theme.grey)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("search-group")
            // Up to 7 lines show whole; more than 7, the first 5 and "Show N more" (search.js SHOWN + 2).
            let all = g.hits.count <= 7 || expanded.contains(g.page.url)
            let rows = SearchLayout.rows(Array(g.hits.prefix(all ? g.hits.count : 5)))
            if !rows.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { k, row in
                        Button { tap { openPage(g.page, line: row.hit.line) } } label: { rowView(row) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("search-row")
                            .overlay(alignment: .top) { if k > 0 { Rectangle().fill(Theme.hair).frame(height: 1) } }
                    }
                    if !all {
                        Button { tap { expanded.insert(g.page.url) } } label: {
                            Text(SearchWords.more(g.hits.count - 5))
                                .font(Theme.serif(15, relativeTo: .subheadline))
                                .underline(color: Theme.hair)
                                .foregroundStyle(Theme.grey)
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.leading, hang + gap)
                .padding(.top, 10)
            }
        }
        .padding(.vertical, 16)
        .overlay(alignment: .top) { if !first { Rectangle().fill(Theme.hair).frame(height: 1) } }
    }

    private func rowView(_ row: SearchLayout.Row) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            if let ch = row.chapter {
                Text(row.chapterIsHit ? marked(ch, row.spans) : AttributedString(ch))
                    .font(Theme.serif(15, relativeTo: .footnote).lowercaseSmallCaps())
                    .tracking(0.6)
                    .foregroundStyle(row.chapterIsHit ? Theme.ink : Theme.grey)
                    .multilineTextAlignment(.leading)
            }
            if let t = row.text {
                Text(marked(t, row.spans))
                    .font(Theme.serif(17))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
            }
        }
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }

    /// The text with the matched words in bold, as the website marks them.
    private func marked(_ text: String, _ spans: [MatchSpan]) -> AttributedString {
        var out = AttributedString()
        let scalars = Array(text.unicodeScalars)
        var at = 0
        for s in spans where s.start >= at && s.end <= scalars.count {
            out += AttributedString(String(String.UnicodeScalarView(scalars[at..<s.start])))
            var hit = AttributedString(String(String.UnicodeScalarView(scalars[s.start..<s.end])))
            hit.inlinePresentationIntent = .stronglyEmphasized
            out += hit
            at = s.end
        }
        out += AttributedString(String(String.UnicodeScalarView(scalars[at...])))
        return out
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
                        .font(Theme.serif(26, relativeTo: .title))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(copy.intro.indices, id: \.self) { i in
                        Text(homeParagraph(copy.intro[i], match: line))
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
            .onAppear {
                if let target { proxy.scrollTo(target, anchor: .center) }
            }
        }
        .navigationTitle(Words.Tab.home)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func homeParagraph(_ paragraph: String, match: String) -> AttributedString {
        var text = AttributedString(paragraph)
        if !match.isEmpty, let range = text.range(of: match) {
            text[range].inlinePresentationIntent = .stronglyEmphasized
        }
        return text
    }

    private func showIntroduction(_ page: SearchPage, line: String) -> Bool {
        guard page.kind == "home", page.id == "index" else { return false }
        fieldFocused = false
        putKeyboardAway()
        homeLine = line
        return true
    }

    private func openPage(_ page: SearchPage, fragment: String?) {
        fieldFocused = false
        putKeyboardAway()
        if let readerDestination { readerDestination(page.url, nil, false); return }
        model.readerReturn = .search
        if TestSwitch.old("F1") { dismiss() }
        model.open(page.url)
        if model.showSearch && !model.coverIsOverSearch { dismiss() }
    }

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
/// serif at 19 points, Return labelled Search.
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

    /// The house serif at 19 points, scaled as body text at this size.
    static func font(_ size: UIContentSizeCategory) -> UIFont {
        UIFontMetrics(forTextStyle: .body).scaledFont(for: UIFont(name: "Iowan Old Style", size: 19) ?? .systemFont(ofSize: 19),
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
