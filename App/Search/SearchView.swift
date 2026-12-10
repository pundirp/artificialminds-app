import SwiftUI
import AMCore

/// Search: one full-height sheet; results grouped by piece, the matched words marked, a tap opens
/// the piece at that sentence (technical design, section 9).
struct SearchView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var results: SearchResults = .empty
    @State private var expanded = Set<URL>()

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    // The note (correction, partial match, no match) and the count, worded by SearchWords; "Loading"
                    // while the index is not in yet.
                    let status = model.search == nil && model.searchQuery.count >= 2 ? SearchStatus.loading : results.status
                    ForEach([SearchWords.note(status), SearchWords.count(status)].filter { !$0.isEmpty }, id: \.self) { line in
                        Text(line).font(.system(size: 15)).foregroundStyle(Theme.grey)
                            .accessibilityAddTraits(.updatesFrequently)
                    }
                    // The mock's look: the page's name in italics over its lines, each line a row with the matched
                    // words in bold and a chevron, hairlines between rows. Grouping and order are the website's.
                    ForEach(Array(results.groups.enumerated()), id: \.offset) { _, g in
                        VStack(alignment: .leading, spacing: 0) {
                            Button { openPage(g.page, fragment: nil) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(marked(g.page.title, g.titleSpans)).font(Theme.serif(17).italic()).foregroundStyle(Theme.inkSoft)
                                    if !g.page.context.isEmpty {
                                        Text(g.page.context).font(Theme.serif(15).italic()).foregroundStyle(Theme.grey)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.bottom, 10)
                                .overlay(alignment: .bottom) { Rectangle().fill(Theme.hair).frame(height: 1) }
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(.isHeader)
                            // Up to 7 lines show whole; more than 7, the first 5 and "Show N more".
                            let all = g.hits.count <= 7 || expanded.contains(g.page.url)
                            ForEach(Array(g.hits.prefix(all ? g.hits.count : 5).enumerated()), id: \.offset) { _, hit in
                                Button { openPage(g.page, line: hit.line) } label: {
                                    HStack(alignment: .center, spacing: 12) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(marked(hit.line.text, hit.spans)).font(Theme.serif(17)).foregroundStyle(Theme.ink)
                                                .multilineTextAlignment(.leading)
                                            if let ch = hit.line.chapter, ch != hit.line.text { SmallCapsLabel(text: ch) }
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        Image(systemName: "chevron.right").font(.system(size: 13)).foregroundStyle(Theme.grey)
                                    }
                                    .padding(.vertical, 14)
                                    .overlay(alignment: .bottom) { Rectangle().fill(Theme.hair).frame(height: 1) }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                            if !all {
                                Button(SearchWords.more(g.hits.count - 5)) { expanded.insert(g.page.url) }
                                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                                    .frame(minHeight: 44)
                            }
                        }
                    }
                }
                .padding(.horizontal, Layout.side)
                .padding(.vertical, 12)
            }
            .searchable(text: $model.searchQuery, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: Text(SearchWords.placeholder))
            // As the website: a quick pass while typing, a fuller one after a 400 ms pause, the full one on Search.
            .task(id: model.searchQuery) {
                let q = model.searchQuery
                results = model.search?.search(q, pass: .typing) ?? .empty
                try? await Task.sleep(for: .milliseconds(400))
                if !Task.isCancelled { results = model.search?.search(q, pass: .paused) ?? .empty }
            }
            .onSubmit(of: .search) { results = model.search?.search(model.searchQuery, pass: .entered) ?? .empty }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    SmallCapsLabel(text: Words.search, color: Theme.ink)
                        .font(Theme.serif(17, relativeTo: .headline).lowercaseSmallCaps())
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() }.fontWeight(.semibold) }   // the mock's word
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    /// The text with the matched words underlined, as the website marks them.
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

    private func openPage(_ page: SearchPage, fragment: String?) {
        dismiss()
        model.open(page.url)
    }

    private func openPage(_ page: SearchPage, line: SearchLine) {
        dismiss()
        guard var c = URLComponents(url: page.url, resolvingAgainstBaseURL: true) else { return }
        c.fragment = line.isHeading ? line.headingID ?? line.fragment : line.fragment
        if let u = c.url { model.open(u) }
    }
}
