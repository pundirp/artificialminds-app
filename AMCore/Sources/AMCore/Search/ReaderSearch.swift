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

    /// The words the list of pieces under the search field is filtered by. With no result and no title of its own to
    /// show, the list is whole (an empty filter), so a search that finds nothing still leads to every piece (the
    /// owner's finding 10).
    public static func mapQuery(_ query: String, titles: [String], hasResults: Bool) -> String {
        hasResults || titles.contains { matches($0, query: query) } ? query : ""
    }
}

extension SearchPass {
    /// The pass the Search key runs in the app. It is the one the website shows when typing pauses, so pressing Search
    /// keeps the results the reader is looking at. The website's own Enter drops the words that only begin with the
    /// last one: "octopus" fell from 3 results to 1 as "octopuses" went (blind list B13).
    public static let searchKey = SearchPass.paused
}

extension SearchEngine {
    /// Keep the site's phrase hits. Its phrase search only considers body lines, so
    /// a quoted full title can otherwise list references without the article itself.
    public func searchForReader(_ input: String, pass: SearchPass = .entered) -> SearchResults {
        let query = input.precomposedStringWithCanonicalMapping
        var result = search(query, pass: pass)
        // A short common word alone ("new", "can", "own") is read as the beginning of a longer one while typing, and the
        // lines that hold the word itself are left out: "new" gave 50 results where the website's Enter gives 199. Once
        // typing pauses the reader gets the longer answer of the two, and Search keeps it.
        if pass == .paused {
            let whole = search(query, pass: .entered)
            if whole.total > result.total { result = whole }
        }
        let folded = SearchText.fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard folded.count > 2, folded.first == 34, folded.last == 34 else { return result }
        let title = folded.dropFirst().dropLast()
        guard let page = pages.first(where: { title.elementsEqual(SearchText.fold($0.title.precomposedStringWithCanonicalMapping)) }) else {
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
