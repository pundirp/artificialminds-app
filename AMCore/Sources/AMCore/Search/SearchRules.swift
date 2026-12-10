import Foundation

// ============================================================================================
// SEARCH RULES SEAM
//
// The website's search (site-map/search.js) and the app must match and rank identically
// (brief; web2/notes/s1-search/NOTES.md). The website's rules are still changing tonight
// ("Forgiving search (in progress)": typo correction, prefixes while typing, loose multi-word
// queries, British and American spellings, ranking). Everything rule-shaped sits behind the
// `SearchRules` protocol below, and nothing else in the engine decides what matches or how
// results are ordered. To drop in the final rules:
//   1. Write a new type conforming to `SearchRules` (port fold, parse, match and rank from the
//      final search.js), give it the index version it reads in `indexVersion`.
//   2. Point `SearchEngine.defaultRules` at it.
//   3. Run tools/search-vectors.mjs against the final search.js and index; commit the vectors.
//      `SearchParityTests` then proves the two agree query by query.
// `WebsiteRulesV1` is a line-by-line port of search.js as it stood on 9 December 2026.
// ============================================================================================

/// One matched word: where it starts and ends in the folded text, in Unicode scalars.
public struct MatchSpan: Sendable, Equatable {
    public var start: Int
    public var end: Int
}

public protocol SearchRules: Sendable {
    /// The `v` of search-index.json these rules were written for.
    var indexVersion: Int { get }
    /// Minimum query length, in non-space folded characters, before results show.
    var minimumCharacters: Int { get }
    /// One scalar in, one scalar out, so a span in the folded text marks the same place in the original.
    func fold(_ text: String) -> [Unicode.Scalar]
    /// The query as the matchers the rules need.
    func parse(_ query: String) -> [WordMatcher]
    /// Where every matcher matches in a folded text; nil when one is missing (unless `any`).
    func spans(_ folded: [Unicode.Scalar], _ words: [WordMatcher], any: Bool) -> [MatchSpan]?
    /// Orders the groups of results.
    func rank(_ groups: [SearchGroup]) -> [SearchGroup]
}

/// One query word: alternatives tried in order at each position, and whether it must start a word.
public struct WordMatcher: Sendable, Equatable {
    public var alternatives: [[Unicode.Scalar]]
    public var atWordStart: Bool
}

/// The website's rules of 9 December 2026, from search.js ("folding", "the query" and `run`).
public struct WebsiteRulesV1: SearchRules {
    public init() {}
    public let indexVersion = 1
    public let minimumCharacters = 2

    static let same: [Unicode.Scalar: Unicode.Scalar] = [
        "\u{2018}": "'", "\u{2019}": "'", "\u{201a}": "'", "\u{201b}": "'", "\u{2032}": "'", "\u{00b4}": "'", "`": "'",
        "\u{201c}": "\"", "\u{201d}": "\"", "\u{201e}": "\"", "\u{2033}": "\"", "\u{00ab}": "\"", "\u{00bb}": "\"",
        "\u{2010}": "-", "\u{2011}": "-", "\u{2012}": "-", "\u{2013}": "-", "\u{2014}": "-", "\u{2015}": "-", "\u{2212}": "-",
        "\u{00a0}": " ", "\u{2009}": " ", "\u{202f}": " ", "\u{2007}": " ",
    ]

    public func fold(_ text: String) -> [Unicode.Scalar] {
        var out: [Unicode.Scalar] = []
        out.reserveCapacity(text.unicodeScalars.count)
        for c in text.unicodeScalars {
            if let m = Self.same[c] { out.append(m); continue }
            if c.value < 128 {
                out.append(c.value >= 65 && c.value <= 90 ? Unicode.Scalar(c.value + 32)! : c)
                continue
            }
            if c.value > 0xFFFF { out.append(c); continue }   // JS keeps each surrogate half as it is
            // NFD, drop U+0300 to U+036F, lower case; keep it only if one UTF-16 unit results.
            let d = String(c).decomposedStringWithCanonicalMapping.unicodeScalars
                .filter { !($0.value >= 0x300 && $0.value <= 0x36f) }
            let dl = String(String.UnicodeScalarView(d)).lowercased()
            if dl.utf16.count == 1, let s = dl.unicodeScalars.first { out.append(s); continue }
            let l = String(c).lowercased()
            if l.utf16.count == 1, let s = l.unicodeScalars.first { out.append(s) } else { out.append(c) }
        }
        return out
    }

    static func isLetterOrNumber(_ s: Unicode.Scalar) -> Bool {
        switch s.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
             .decimalNumber, .letterNumber, .otherNumber: return true
        default: return false
        }
    }

    static func isSpaceOrHyphen(_ s: Unicode.Scalar) -> Bool {
        // JS /[\s\-]+/: \s is White_Space plus U+FEFF.
        s == "-" || s.properties.isWhitespace || s.value == 0xFEFF
    }

    public func parse(_ query: String) -> [WordMatcher] {
        let f = fold(query)
        var words: [[Unicode.Scalar]] = []
        var cur: [Unicode.Scalar] = []
        var pieces: [[Unicode.Scalar]] = []
        for s in f {
            if Self.isSpaceOrHyphen(s) { pieces.append(cur); cur = [] } else { cur.append(s) }
        }
        pieces.append(cur)
        let leading: Set<Unicode.Scalar> = ["\"", "'", "(", "["]
        let trailing: Set<Unicode.Scalar> = ["\"", "'", ".", ",", ";", ":", "!", "?", ")", "]"]
        var seen = Set<String>()
        for w in pieces {
            var t = w[...]
            while let c = t.first, leading.contains(c) { t = t.dropFirst() }
            while let c = t.last, trailing.contains(c) { t = t.dropLast() }
            let word = t.isEmpty ? w : Array(t)
            let key = String(String.UnicodeScalarView(word))
            if !word.isEmpty && !seen.contains(key) { seen.insert(key); words.append(word) }
        }
        return words.map { w in
            let lead = (w.first.map(Self.isLetterOrNumber) ?? false) || (w.count > 1 && Self.isLetterOrNumber(w[1]))
            return WordMatcher(alternatives: Self.stem(w), atWordStart: lead)
        }
    }

    /// search.js `stem`: a plural in the query also finds the singular.
    static func stem(_ w: [Unicode.Scalar]) -> [[Unicode.Scalar]] {
        let s = String(String.UnicodeScalarView(w))
        guard w.count >= 4, w.allSatisfy({ $0.value >= 97 && $0.value <= 122 }) else { return [w] }
        if s.hasSuffix("ies") { let b = Array(w.dropLast(3)); return [b + ["y"], b + ["i", "e"]] }
        if ["shes", "ches", "sses", "xes", "zes"].contains(where: { s.hasSuffix($0) }) && w.count - 2 >= 3 {
            return [Array(w.dropLast(2))]
        }
        if s.hasSuffix("s") && !s.hasSuffix("ss") && !s.hasSuffix("us") && !s.hasSuffix("is") && w.count - 1 >= 4 {
            return [Array(w.dropLast())]
        }
        return [w]
    }

    public func spans(_ f: [Unicode.Scalar], _ words: [WordMatcher], any: Bool) -> [MatchSpan]? {
        var out: [MatchSpan] = []
        for m in words {
            var found = false
            var i = 0
            // The JS regex consumes the one character before the word; scanning from i, a match is
            // found at the first position p >= i where the boundary holds and an alternative follows.
            while i <= f.count {
                var hit: (start: Int, len: Int)?
                var p = i
                while p <= f.count {
                    // Boundary: at the start of the text (only when p == 0), or a non-letter at p
                    // followed by the word at p + 1. Without a boundary the word may start at p.
                    if m.atWordStart {
                        if p == 0, let len = Self.matchAt(f, 0, m.alternatives) { hit = (0, len); break }
                        if p < f.count, !Self.isLetterOrNumber(f[p]), let len = Self.matchAt(f, p + 1, m.alternatives) {
                            hit = (p + 1, len); break
                        }
                    } else if let len = Self.matchAt(f, p, m.alternatives) {
                        hit = (p, len); break
                    }
                    p += 1
                }
                guard let h = hit else { break }
                if h.len > 0 { out.append(MatchSpan(start: h.start, end: h.start + h.len)); found = true }
                let consumedFrom = m.atWordStart && h.start > 0 ? h.start - 1 : h.start
                let next = h.start + h.len
                i = next == consumedFrom ? next + 1 : next
            }
            if !found && !any { return nil }
        }
        out.sort { $0.start != $1.start ? $0.start < $1.start : $0.end > $1.end }
        var merged: [MatchSpan] = []
        for s in out {
            if var last = merged.last, s.start <= last.end {
                last.end = max(last.end, s.end)
                merged[merged.count - 1] = last
            } else {
                merged.append(s)
            }
        }
        return merged
    }

    static func matchAt(_ f: [Unicode.Scalar], _ at: Int, _ alternatives: [[Unicode.Scalar]]) -> Int? {
        for alt in alternatives {
            guard at + alt.count <= f.count else { continue }
            var ok = true
            for k in 0..<alt.count where f[at + k] != alt[k] { ok = false; break }
            if ok { return alt.count }
        }
        return nil
    }

    /// search.js `run`: pictures last, a page whose name matches first, then more matches, then
    /// the index's own order.
    public func rank(_ groups: [SearchGroup]) -> [SearchGroup] {
        groups.sorted { a, b in
            let pa = a.page.kind == "pictures", pb = b.page.kind == "pictures"
            if pa != pb { return !pa }
            if a.named != b.named { return a.named }
            if a.hits.count != b.hits.count { return a.hits.count > b.hits.count }
            return a.page.order < b.page.order
        }
    }
}
