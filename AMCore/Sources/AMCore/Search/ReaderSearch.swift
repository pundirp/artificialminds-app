import Foundation

/// The native site map and Search share the website's punctuation equivalents.
/// Keep the original strings for display and for the reader's anchors.
public enum ReaderSearch {
    private static func punctuation(_ text: String) -> String {
        String(decoding: text.utf16.map { SearchText.same[$0] ?? $0 }, as: UTF16.self)
    }

    public static func matches(_ title: String, query: String) -> Bool {
        punctuation(title).localizedCaseInsensitiveContains(punctuation(query))
    }
}

extension SearchEngine {
    /// Keep the site's phrase hits. Its phrase search only considers body lines, so
    /// a quoted full title can otherwise list references without the article itself.
    public func searchForReader(_ input: String, pass: SearchPass = .entered) -> SearchResults {
        // A pasted combining mark can otherwise split a word in two. Normalize only
        // the query so all highlighted ranges still refer to the original article text.
        let query = input.precomposedStringWithCanonicalMapping
        var result = search(query, pass: pass)
        let folded = SearchText.fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard folded.count > 2, folded.first == 34, folded.last == 34 else { return result }
        let title = folded.dropFirst().dropLast()
        guard let page = pages.first(where: { title.elementsEqual(SearchText.fold($0.title)) }) else {
            return result
        }

        let hits: [SearchHit]
        if let current = result.groups.firstIndex(where: { $0.page == page }) {
            hits = result.groups.remove(at: current).hits
        } else {
            hits = []
            result.total += 1
        }
        let span = MatchSpan(start: 0, end: page.title.unicodeScalars.count)
        result.groups.insert(SearchGroup(page: page, hits: hits, titleSpans: [span],
                                         contextSpans: [], named: true), at: 0)
        result.status = .results(total: result.total, correction: nil, partial: nil)
        return result
    }
}
