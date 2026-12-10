import SwiftUI
import AMCore

/// Search: one full-height sheet; results grouped by piece, the matched words marked, a tap opens
/// the piece at that sentence (technical design, section 9).
struct SearchView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var results: SearchResults = .empty

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    if !model.searchQuery.isEmpty, model.searchQuery.count >= 2 {
                        Text(results.countLine).font(.system(size: 15)).foregroundStyle(Theme.grey)
                            .accessibilityAddTraits(.updatesFrequently)
                    }
                    ForEach(Array(results.groups.enumerated()), id: \.offset) { _, g in
                        VStack(alignment: .leading, spacing: 8) {
                            Button { openPage(g.page, fragment: nil) } label: {
                                Text(marked(g.page.title, g.titleSpans)).font(Theme.serif(21)).foregroundStyle(Theme.ink)
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(.isHeader)
                            if !g.page.context.isEmpty {
                                Text(g.page.context).font(Theme.serif(16).italic()).foregroundStyle(Theme.inkSoft)
                            }
                            ForEach(Array(g.hits.prefix(g.hits.count <= 7 ? 7 : 5).enumerated()), id: \.offset) { _, hit in
                                Button { openPage(g.page, line: hit.line) } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        if let ch = hit.line.chapter, ch != hit.line.text { SmallCapsLabel(text: ch) }
                                        Text(marked(hit.line.text, hit.spans)).font(Theme.serif(17)).foregroundStyle(Theme.ink)
                                            .multilineTextAlignment(.leading)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, Layout.side)
                .padding(.vertical, 12)
            }
            .searchable(text: $model.searchQuery, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: Text("Search Artificial Minds"))   // Placeholder words from the website, awaiting approval.
            .onChange(of: model.searchQuery, initial: true) { _, q in results = model.search?.search(q) ?? .empty }
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(Words.close) { dismiss() } } }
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
            hit.underlineStyle = .single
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
