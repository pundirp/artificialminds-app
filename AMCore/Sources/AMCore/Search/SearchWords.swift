import Foundation

/// Which lines show above the results: the case is data, the sentences live only in `SearchWords`.
public enum SearchStatus: Sendable, Equatable {
    /// Fewer than two characters other than spaces: no list and no lines.
    case tooShort
    /// The search index is not there yet (website: "Loading the search.").
    case loading
    /// The search index could not load.
    case failed
    /// While typing, the word being typed matches nothing yet: the list empties, with no line.
    case quiet
    /// Results. `correction` is the query as corrected, when a word was corrected or split (rule 10).
    case results(total: Int, correction: String?, partial: SearchPartial?)
    /// Nothing found. `severalWords`: two words or more (one-letter words count), or a quoted phrase.
    case noMatch(severalWords: Bool)
}

/// The partial-match line (rule 10). It is said only in the final pass, never while a word is being typed.
public enum SearchPartial: Sendable, Equatable {
    /// "Nothing has all these words. These results have the most of them."
    case mostWords
    /// "No sentence has all these words. These chapters do."
    case chaptersOnly
}

/// Every sentence search shows, in one place, worded as the website (site-map/search.js `WORDS`, placeholders
/// awaiting the owner's approval there too). Change the wording here and only here.
public enum SearchWords {
    public static let label = "Search Artificial Minds"
    public static let placeholder = "Search Artificial Minds"
    public static let placeholderShort = "Search"
    public static let clear = "Clear"
    public static let results = "Search results"
    public static let none = "Nothing on Artificial Minds has this word."
    public static let noneMany = "Nothing on Artificial Minds has these words."
    public static let one = "1 result"
    public static func many(_ n: Int) -> String { grouped(n) + " results" }
    public static func counted(_ n: Int) -> String { n == 1 ? one : many(n) }
    public static func more(_ n: Int) -> String { "Show \(n) more" }
    public static func showing(_ words: String) -> String { "These results are for \u{201C}\(words)\u{201D}." }
    public static let chapters = "No sentence has all these words. These chapters do."
    public static let closest = "Nothing has all these words. These results have the most of them."
    public static let wait = "Loading the search."
    public static let failed = "The search could not load. Check the connection, then type again."

    /// The first line: the correction, the partial-match sentence, or the no-match or loading sentence.
    public static func note(_ s: SearchStatus) -> String {
        switch s {
        case .tooShort, .quiet: return ""
        case .loading: return wait
        case .failed: return failed
        case .noMatch(let several): return several ? noneMany : none
        case .results(_, let correction, let partial):
            var parts: [String] = []
            if let c = correction { parts.append(showing(c)) }
            switch partial {
            case .mostWords: parts.append(closest)
            case .chaptersOnly: parts.append(chapters)
            case nil: break
            }
            return parts.joined(separator: " ")
        }
    }

    /// The second line: the count.
    public static func count(_ s: SearchStatus) -> String {
        guard case .results(let total, _, _) = s else { return "" }
        return counted(total)
    }

    /// What VoiceOver says once the reader has stopped typing: the two lines as they stand on the screen.
    public static func spoken(_ s: SearchStatus) -> String {
        [note(s), count(s)].filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// 12,345: commas between thousands, as the website writes the count.
    static func grouped(_ n: Int) -> String {
        let d = Array(String(n))
        var out = ""
        for (i, c) in d.enumerated() {
            if i > 0 && (d.count - i) % 3 == 0 { out.append(",") }
            out.append(c)
        }
        return out
    }
}
