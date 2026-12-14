import Foundation

/// How the website's search draws a page's lines (search.js `group`, `put` and `marked`, the concordance layout of
/// 10 December 2026), as data for the app's view: each matching line a row, its chapter (small capitals) written
/// once above a run of lines in that chapter, a chapter heading that matched shown as the chapter alone, and a long
/// sentence cut around its first match.
public enum SearchLayout {
    /// search.js `SNIP`: a longer sentence is cut around its first match.
    public static let snip = 240

    public struct Row: Sendable, Equatable {
        /// The chapter's name above the line: only on the first line of a run in one chapter.
        public var chapter: String?
        /// The chapter's name is the matched line itself (a chapter heading that matched), drawn in ink and marked.
        public var chapterIsHit: Bool
        /// The line's text and marks, cut when long. Nil when the row is the chapter alone.
        public var text: String?
        public var spans: [MatchSpan]
        /// The line the row opens.
        public var hit: SearchHit
    }

    /// The rows for `hits` (the lines shown so far), in order.
    public static func rows(_ hits: [SearchHit]) -> [Row] {
        var out: [Row] = []
        var key: String?? = .none
        for hit in hits {
            let l = hit.line
            let own = l.isHeading && l.chapter == nil
            let ch: String? = own ? l.text : l.chapter
            // search.js keys a run by the chapter heading's place; a matched chapter heading and the lines under it share it.
            let k: String = ch.map { "ch:\($0)" } ?? "top"
            let fresh: Bool
            if case .some(let prev) = key { fresh = prev != k } else { fresh = true }
            key = .some(k)
            let same = !own && ch != nil && trimmedFold(l.text) == trimmedFold(ch!)
            if (own || same) && !fresh { continue }
            if own || same {
                out.append(Row(chapter: ch, chapterIsHit: own, text: nil, spans: own ? hit.spans : [], hit: hit))
                continue
            }
            let cut = snippet(l.text, hit.spans)
            out.append(Row(chapter: fresh ? ch : nil, chapterIsHit: false, text: cut.text, spans: cut.spans, hit: hit))
        }
        return out
    }

    /// search.js `marked(..., cut: true)`: a text over 240 characters is cut to 240 around its first match, at word
    /// breaks, with an ellipsis at each cut end. Spans are moved to the cut text and clipped to it. Counted in Unicode
    /// scalars, as `MatchSpan` is.
    public static func snippet(_ text: String, _ spans: [MatchSpan]) -> (text: String, spans: [MatchSpan]) {
        let s = Array(text.unicodeScalars)
        guard s.count > snip, let first = spans.first else { return (text, spans) }
        var from = max(0, first.start - 70), pre = "", post = ""
        if from > 0 {
            if let sp = s[from...].firstIndex(of: " "), sp < first.start { from = sp + 1 }
            pre = "\u{2026}"
        }
        var to = min(s.count, from + snip)
        if to < s.count {
            // lastIndexOf(' ', to) also looks at position `to` itself, so a space right at the limit keeps the last word.
            if let sp = s[...to].lastIndex(of: " "), sp > first.end { to = sp }
            post = "\u{2026}"
        }
        let body = String(String.UnicodeScalarView(s[from..<to]))
        let shift = pre.unicodeScalars.count - from
        let moved = spans.compactMap { m -> MatchSpan? in
            let a = max(m.start, from), b = min(m.end, to)
            return b > a ? MatchSpan(start: a + shift, end: b + shift) : nil
        }
        return (pre + body + post, moved)
    }

    static func trimmedFold(_ s: String) -> String {
        SearchText.str(SearchText.fold(s)).trimmingCharacters(in: .whitespaces)
    }
}
