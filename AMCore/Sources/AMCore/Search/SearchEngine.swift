import Foundation

/// One line a result can show: a page's card line, a heading or a sentence.
public struct SearchLine: Sendable, Equatable {
    public var text: String
    public var isHeading: Bool
    /// The page's card line (the line under its title on Home).
    public var isCard: Bool
    /// The chapter heading above it (nil for a chapter heading itself), and where that chapter opens.
    public var chapter: String?
    public var chapterFragment: String?
    /// Where the line opens (rule 11): an element id, a `:~:text=` link, or both. Empty: the top of the page.
    public var fragment: String
    /// The heading's id when there is one, for the reader's own `goto`.
    public var headingID: String?
    /// Where the line stands among its page's lines, for a list drawn in the page's order.
    public var place: Int = 0
}

public struct SearchPage: Sendable, Equatable {
    public var id: String
    public var title: String
    public var url: URL
    public var kind: String
    /// "Experiment 3 · Can Artificial Minds Feel? Search Me." for an experiment.
    public var context: String
    public var order: Int
    /// The project's number as the site map writes it ("2a", "6b", "1"), the parent's for an experiment; empty for a
    /// page outside the projects. search.js's `num`, drawn large beside the title.
    public var number: String = ""

    /// The number split as search.js draws it: the digits large, the letters after them smaller ("2" and "a").
    public var numberParts: (digits: String, letters: String)? {
        let d = number.prefix { $0.isASCII && $0.isNumber }
        return d.isEmpty ? nil : (String(d), String(number.dropFirst(d.count)))
    }
}

/// A matched word: where it starts and ends in the line's text, counted in Unicode scalars.
public struct MatchSpan: Sendable, Equatable {
    public var start: Int
    public var end: Int
    public init(start: Int, end: Int) { self.start = start; self.end = end }
}

public struct SearchHit: Sendable, Equatable {
    public var line: SearchLine
    public var spans: [MatchSpan]
    /// The line has every word of the query, and its part of the page scored this much: the order of `SearchGroup.hits`,
    /// kept so that lines of two pages can be ordered together.
    public var whole: Bool = false
    public var score: Double = 0
}

public struct SearchGroup: Sendable, Equatable {
    public var page: SearchPage
    /// Every line found, in the website's order. Show the first 5, or all when there are 7 or fewer;
    /// "Show N more" (`SearchWords.more`) opens the rest.
    public var hits: [SearchHit]
    public var titleSpans: [MatchSpan]
    public var contextSpans: [MatchSpan]
    /// The page's own title or label holds every deciding word (rule 9).
    public var named: Bool
}

public struct SearchResults: Sendable, Equatable {
    public var groups: [SearchGroup]
    /// Lines found, with 1 for a page shown by its name alone.
    public var total: Int
    public var status: SearchStatus
    public static let empty = SearchResults(groups: [], total: 0, status: .tooShort)
    /// The first line above the results (correction, partial match, no match), from `SearchWords`.
    public var noteLine: String { SearchWords.note(status) }
    /// The count, "1 result" or "1,234 results", empty when nothing was found.
    public var countLine: String { SearchWords.count(status) }
}

/// The two passes of rule 4. `typing`: a key was pressed (the website runs it 60 ms after the key);
/// `paused`: 400 ms without a key, or Clear, Escape or an address; `entered`: Enter or the Search key.
public enum SearchPass: Sendable { case typing, paused, entered }

/// The website's search (site-map/search.js `Engine`, 10 December 2026), ported rule for rule.
/// Strings are compared as JavaScript compares them, by UTF-16 code units.
public final class SearchEngine: @unchecked Sendable {
    // ---- the index, read once
    struct Vocab {
        var n = 0, pg = 0, last = -1
        var mid: [String: Int] = [:]
        var midOrder: [String] = []
        var nmid = 0
    }
    struct Line {
        var t: String
        var f: U16 = []
        var head = false, card = false, sent = false
        var at: Double
        var ch: Int?            // index of its chapter heading in the page
        var frag: String
        var headingID: String?
        var n = 0, page = 0, rec = 0, idx = 0
        var key: U16 = []
        var toks: [SearchText.Token] = []
        var sw = ""
    }
    struct Head { var t: String; var a: String; var ch: Bool; var i: Int; var link: String }
    struct Page {
        var id: String, title: String, url: URL, kind: String, order: Int, prose: Bool, context: String
        var number = ""
        var ftitle: U16, fcontext: U16
        var tset: Set<String> = [], oset: Set<String> = []
        var otoks: [String] = []
        var heads: [Head] = []
        var lines: [Int] = []
    }

    var pagesInt: [Page] = []
    var lines: [Line] = []
    var recPage: [Int] = []
    var recLen: [Int] = []
    var post: [String: [Int]] = [:]
    var avg = 1.0
    var vocab: [String: Vocab] = [:]
    var sorted: [String] = []
    var byLen: [UInt8: [[[UInt8]]]] = [:]
    var stemOf: [String: String] = [:]
    var group: [String: [String]] = [:]
    var npages = 0
    var pairsTable: [String: Int] = [:]
    var nwords = 0

    private var near: [String: Cand?] = [:]
    private let lock = NSLock()
    private let variantRules: [(NSRegularExpression, String)]

    /// The pages, in the index's order.
    public private(set) var pages: [SearchPage] = []

    public init(index: SearchIndex) {
        variantRules = Self.variantPatterns.map { (try! NSRegularExpression(pattern: $0.0), $0.1) }
        let byID = Dictionary(index.pages.map { ($0.id, $0) }, uniquingKeysWith: { _, b in b })
        for (s, words) in index.stems { group[s] = words; for w in words { stemOf[w] = s } }
        var recs: [Int] = []
        for (order, p) in index.pages.enumerated() {
            let parent = p.parent.flatMap { byID[$0] }
            let a = p.anchors
            let heads: [Head] = p.headings.enumerated().map { i, h in
                let near = h.near >= 0 && h.near < a.count ? a[h.near] : ""
                let words = h.anchor.hasPrefix(":~:")
                return Head(t: h.text, a: h.anchor, ch: h.isChapter, i: i, link: h.landing.map { $0.link(h.text) } ?? (words ? near + h.anchor : (h.anchor.isEmpty ? near : h.anchor)))
            }
            var chapterOf: [Int?] = []
            var cur: Int?
            for h in heads { if h.ch { cur = h.i }; chapterOf.append(cur) }
            let context = parent.map { (p.label.map { $0 + " \u{00B7} " } ?? "") + $0.title } ?? ""
            // Index canonical equivalents together. Keep source strings intact for
            // display, text directives, and the final conversion of highlights.
            let title = p.title.precomposedStringWithCanonicalMapping
            let normalizedContext = context.precomposedStringWithCanonicalMapping
            var page = Page(id: p.id, title: p.title, url: p.url, kind: p.kind, order: order,
                            prose: p.kind != "pictures" && p.path != "404.html", context: context,
                            ftitle: SearchText.fold(title), fcontext: SearchText.fold(normalizedContext), heads: heads)
            page.number = p.number ?? parent?.number ?? ""
            if page.prose { npages += 1 }
            let fname = SearchText.fold(title + " \u{00B7} " + normalizedContext)
            let fown = SearchText.fold(title + (p.label.map { " \u{00B7} " + $0.precomposedStringWithCanonicalMapping } ?? ""))
            for t in SearchText.tokens(fname) { page.tset.insert(t.w) }
            page.otoks = SearchText.tokens(fown).map(\.w)
            page.oset = Set(page.otoks)
            _ = learn(Array(title.utf16), page.ftitle, -1, &page, false)
            var pl: [Line] = []
            if let b = p.card { pl.append(Line(t: b, card: true, at: -2, ch: nil, frag: "")) }
            for h in heads {
                pl.append(Line(t: h.t, head: true, at: Double(h.i), ch: h.ch ? nil : chapterOf[h.i],
                               frag: h.link, headingID: Self.idOf(h.a)))
            }
            for (i, s) in p.sentences.enumerated() {
                // rule 11: where a sentence's link lands
                let h: Head? = s.heading >= 0 && s.heading < heads.count ? heads[s.heading] : nil
                let headId = h.flatMap { Self.idOf($0.a) } ?? ""
                let idAnchor = s.anchor >= 0 && s.anchor < a.count ? a[s.anchor] : headId
                var frag = ""
                if let x = s.landing { frag = x.link(s.text) }
                else if page.kind == "pictures", let h { frag = h.a }
                else if s.linkWords != 0 {
                    frag = idAnchor + SearchText.directive(s.text, s.linkWords, s.prefix)
                    if idAnchor.isEmpty, let h, h.a.hasPrefix(":~:text=") { frag += "&" + h.a.dropFirst(3) }
                } else if !idAnchor.isEmpty { frag = idAnchor }
                else if let h { frag = h.link }
                pl.append(Line(t: s.text, sent: true, at: Double(s.heading) + 0.5 + Double(i) / 1e6,
                               ch: h.flatMap { chapterOf[$0.i] }, frag: frag, headingID: h.flatMap { Self.idOf($0.a) }))
            }
            pl = pl.enumerated().sorted { $0.element.at != $1.element.at ? $0.element.at < $1.element.at : $0.offset < $1.offset }.map(\.element)
            var recOf: [String: Int] = [:]
            for (i, var l) in pl.enumerated() {
                l.n = i; l.page = order
                let part = l.head && l.ch == nil ? "h\(l.at)" : l.ch.map { "h\(Double($0))" } ?? "top"
                if recOf[part] == nil { recOf[part] = recs.count; recs.append(0); recPage.append(order) }
                l.rec = recOf[part]!
                l.idx = lines.count
                let source = Array(l.t.precomposedStringWithCanonicalMapping.utf16)
                l.f = SearchText.fold(source)
                l.key = SearchText.trim(l.f)
                l.toks = SearchText.tokens(l.f)
                l.sw = l.toks.map(\.w).joined(separator: " ")
                recs[l.rec] += learn(source, l.f, l.idx, &page, l.sent, toks: l.toks)
                page.lines.append(l.idx)
                lines.append(l)
            }
            pagesInt.append(page)
        }
        recLen = recs
        avg = Double(recs.reduce(0, +)) / Double(max(1, recs.count))
        sorted = vocab.keys.sorted(by: SearchText.less)
        for w in sorted where SearchText.isAZ(w) {
            let b = Array(w.utf8)
            var list = byLen[b[0], default: []]
            while list.count <= b.count { list.append([]) }
            list[b.count].append(b)
            byLen[b[0]] = list
        }
        // the table of letter pairs (rule 6, "looks like a word")
        for k in vocab.keys where SearchText.isAZ(k) {
            nwords += 1
            let x = Array(("^" + k + "$").utf8)
            var seen = Set<String>()
            for j in 0..<(x.count - 1) {
                let bg = String(decoding: x[j...j + 1], as: UTF8.self)
                if seen.insert(bg).inserted { pairsTable[bg, default: 0] += 1 }
            }
        }
        pages = pagesInt.map { SearchPage(id: $0.id, title: $0.title, url: $0.url, kind: $0.kind, context: $0.context, order: $0.order, number: $0.number) }
    }

    static func idOf(_ a: String) -> String? { a.isEmpty || a.hasPrefix(":~:") ? nil : a }

    /// Every word of a line: counted, its page, how the site writes it in the middle of a sentence (rule 12),
    /// and the line added to the word's list. Returns the number of words.
    private func learn(_ orig: U16, _ f: U16, _ li: Int, _ page: inout Page, _ sentence: Bool, toks: [SearchText.Token]? = nil) -> Int {
        let t = toks ?? SearchText.tokens(f)
        for i in 0..<t.count {
            let w = t[i].w
            var v = vocab[w] ?? Vocab()
            v.n += 1
            if page.prose && v.last != page.order { v.last = page.order; v.pg += 1 }
            var o = Array(orig[t[i].s..<t[i].e])
            if o.count >= 2 && (o[o.count - 2] == 0x27 || o[o.count - 2] == 0x2019) && o[o.count - 1] == 115 { o.removeLast(2) }
            o.removeAll { $0 == 0x27 || $0 == 0x2019 }
            if sentence && i > 0 {
                var gap = Array(orig[t[i - 1].e..<t[i].s])
                while let c = gap.last, SearchText.isSpace(c) { gap.removeLast() }
                let stop: Set<UInt16> = [0x2E, 0x21, 0x3F, 0x3A, 0x22, 0x201C, 0x2018, 0x28]
                let addr: Set<UInt16> = [0x2F, 0x2E, 0x40, 0x5F, 0x2D]
                let before = t[i].s > 0 ? orig[t[i].s - 1] : 0
                let after = t[i].e < orig.count ? orig[t[i].e] : 0
                if !(gap.last.map(stop.contains) ?? false) && !addr.contains(before) && !addr.contains(after) {
                    let os = SearchText.str(o)
                    if v.mid[os] == nil { v.midOrder.append(os) }
                    v.mid[os, default: 0] += 1
                    v.nmid += 1
                }
            }
            vocab[w] = v
            if li >= 0 { post[w, default: []].append(li) }
        }
        return t.count
    }

    // ---- rule 5a: common words; rule 12: the word as the site writes it

    func common(_ w: String) -> Bool {
        guard let v = vocab[w] else { return false }
        return v.pg * 2 >= npages && !SearchText.isDigits(w)
    }

    func written(_ w: String) -> String {
        guard let v = vocab[w], v.nmid > 0 else { return w }
        if let c = v.mid[w], c * 10 >= v.nmid * 3 { return w }
        var best = w, n = 0
        for k in Self.jsOrder(v.midOrder) where v.mid[k]! > n && SearchText.str(SearchText.fold(k)) == w { best = k; n = v.mid[k]! }
        return best
    }

    func lowerBound(_ p: String) -> Int {
        var lo = 0, hi = sorted.count
        while lo < hi { let mid = (lo + hi) >> 1; if SearchText.less(sorted[mid], p) { lo = mid + 1 } else { hi = mid } }
        return lo
    }
    func hasPrefix(_ p: String) -> Bool { let i = lowerBound(p); return i < sorted.count && SearchText.starts(sorted[i], p) }
    func prefixed(_ p: String, _ cap: Int) -> [String] {
        var out: [String] = []
        var i = lowerBound(p)
        while i < sorted.count && SearchText.starts(sorted[i], p) {
            if sorted[i] != p && !common(sorted[i]) { out.append(sorted[i]) }
            i += 1
        }
        if out.count > cap {
            out = out.enumerated().sorted { a, b in
                let na = vocab[a.element]!.n, nb = vocab[b.element]!.n
                return na != nb ? na > nb : a.offset < b.offset
            }.prefix(cap).map(\.element)
        }
        return out
    }

    // ---- rule 5b: British and American spellings
    static let variantPatterns: [(String, String)] = [
        ("^([a-z]{2,})our(s|ed|ing|ite|ites|able|ably|er|ers|ful|less)?$", "$1or$2"),
        ("^([a-z]{2,})or(s|ed|ing|ite|ites|able|ably|er|ers|ful|less)?$", "$1our$2"),
        ("^([a-z]{3,})is(e|es|ed|ing|er|ers|ation|ations)$", "$1iz$2"),
        ("^([a-z]{3,})iz(e|es|ed|ing|er|ers|ation|ations)$", "$1is$2"),
        ("^([a-z]{2,})ys(e|es|ed|ing)$", "$1yz$2"),
        ("^([a-z]{2,})yz(e|es|ed|ing)$", "$1ys$2"),
        ("^([a-z]{2,})([tb])re(s|d)?$", "$1$2er$3"),
        ("^([a-z]{2,})([tb])er(s|ed)?$", "$1$2re$3"),
        ("^([a-z]*[aeiou])ll(ed|ing|er|ers)$", "$1l$2"),
        ("^([a-z]*[aeiou])l(ed|ing|er|ers)$", "$1ll$2"),
        ("^([a-z]{3,})ogue(s)?$", "$1og$2"),
        ("^([a-z]{3,})og(s)?$", "$1ogue$2"),
        ("^grey(s|er|est|ish)?$", "gray$1"),
        ("^gray(s|er|est|ish)?$", "grey$1"),
    ]
    func variants(_ w: String) -> [String] {
        var out: [String] = []
        guard SearchText.isAZ(w), w.utf8.count >= 4 else { return out }
        let ns = w as NSString
        let range = NSRange(location: 0, length: ns.length)
        for (re, tpl) in variantRules {
            guard re.firstMatch(in: w, range: range) != nil else { continue }
            let v = re.stringByReplacingMatches(in: w, range: range, withTemplate: tpl)
            if v != w && !out.contains(v) && (vocab[v] != nil || (v.utf8.count >= 6 && hasPrefix(v))) { out.append(v) }
        }
        return out
    }

    // ---- rule 5d: endings
    static let endings: [(String, String)] = [("ies", "y"), ("es", ""), ("s", ""), ("ed", ""), ("ed", "e"), ("d", ""), ("ing", ""),
        ("ing", "e"), ("ers", ""), ("er", ""), ("ly", ""), ("ise", ""), ("ize", ""), ("ised", ""), ("ized", "")]
    func bases(_ w: String) -> [String] {
        var out: [String] = []
        let u = Array(w.utf16)
        for (e, r) in Self.endings {
            let el = e.utf16.count
            if u.count - el < 4 || !u.suffix(el).elementsEqual(e.utf16) { continue }
            if e == "s" && w.hasSuffix("ss") { continue }
            let b = SearchText.str(Array(u.dropLast(el))) + r
            if !out.contains(b) { out.append(b) }
        }
        return out
    }

    // ---- rule 5: the site's words a query word stands for
    enum Wt { static let exact = 1.0, variant = 0.9, stem = 0.7, prefix = 0.6, fixed = 0.4, fixedStem = 0.3 }

    struct Term { var w: String; var words: Weights; var prefix: String; var fixed: String; var common: Bool }

    func expand(_ w: String, _ typing: Bool, _ alone: Bool) -> Term {
        var words = Weights()
        func add(_ x: String, _ wt: Double) { if vocab[x] != nil && !((words[x] ?? -1) >= wt) { words.set(x, wt) } }
        func stems(_ x: String, _ wt: Double) { for y in stemOf[x].flatMap({ group[$0] }) ?? [] { add(y, wt) } }
        add(w, Wt.exact)
        for v in variants(w) {
            add(v, Wt.variant)
            if vocab[v] == nil {
                for x in prefixed(v, 50) where Self.variantEndings.contains(String(x.dropFirst(v.count))) { add(x, Wt.variant) }
            }
            stems(v, Wt.stem)
        }
        stems(w, Wt.stem)
        if vocab[w] == nil && SearchText.isAZ(w) {
            var found = false
            for b in bases(w) where vocab[b] != nil { found = true; add(b, Wt.stem); stems(b, Wt.stem) }
            if !found && Self.verbEnding(w) {
                for b in bases(w) where b.utf16.count >= 5 {
                    var i = lowerBound(b)
                    while i < sorted.count && SearchText.starts(sorted[i], b) {
                        if sorted[i].utf16.count - b.utf16.count <= 4 { add(sorted[i], Wt.stem) }
                        i += 1
                    }
                }
            }
        }
        var prefix = ""
        let none = words.isEmpty
        let n = w.utf16.count
        if (typing && n >= (alone ? 2 : 3)) || (none && n >= 4) {
            let list = prefixed(w, n == 2 ? 120 : 400)
            for x in list { add(x, vocab[w] != nil ? Wt.prefix / 2 : Wt.prefix) }
            if !list.isEmpty { prefix = w }
        }
        return Term(w: w, words: words, prefix: prefix, fixed: "", common: common(w))
    }
    static let variantEndings: Set<String> = ["s", "es", "d", "ed", "ing", "r", "rs", "er", "ers", "ation", "ations"]
    /// /(?:is|iz|ys|yz)(?:e|es|ed|ing)$/
    static func verbEnding(_ w: String) -> Bool {
        for e in ["e", "es", "ed", "ing"] where w.hasSuffix(e) {
            let stem = w.dropLast(e.count)
            if ["is", "iz", "ys", "yz"].contains(where: { stem.hasSuffix($0) }) { return true }
        }
        return false
    }

    // ---- rule 6: typos
    static func isVowel(_ c: UInt8) -> Bool { c == 97 || c == 101 || c == 105 || c == 111 || c == 117 || c == 121 }
    static let nearKey: [UInt8: Set<UInt8>] = {
        let rows = ["qwertyuiop", "asdfghjkl", "zxcvbnm"].map { Array($0.utf8) }
        var m: [UInt8: Set<UInt8>] = [:]
        func at(_ r: Int, _ i: Int) -> UInt8? { r >= 0 && r < rows.count && i >= 0 && i < rows[r].count ? rows[r][i] : nil }
        for (r, row) in rows.enumerated() {
            for i in 0..<row.count {
                let c = row[i]
                for x in [at(r, i - 1), at(r, i + 1), at(r - 1, i), at(r - 1, i + 1), at(r + 1, i - 1), at(r + 1, i)] {
                    if let x { m[c, default: []].insert(x) }
                }
            }
        }
        return m
    }()

    func wordlike(_ w: [UInt8]) -> Bool {
        let y = [UInt8(94)] + w + [UInt8(36)]
        let least = max(3.0, Double(nwords) / 1000)
        for i in 0..<(y.count - 1) {
            let bg = String(decoding: y[i...i + 1], as: UTF8.self)
            if !(Double(pairsTable[bg] ?? 0) >= least) { return false }
        }
        return true
    }

    static func cost(_ a: [UInt8], _ b: [UInt8], _ max: Int, short: Bool) -> Int {
        let la = a.count, lb = b.count
        if abs(la - lb) > max { return max + 1 }
        if la > 60 || lb > 60 { return max + 1 }
        func ch(_ s: [UInt8], _ i: Int) -> UInt8 { i >= 0 && i < s.count ? s[i] : 0 }
        func indel(_ s: [UInt8], _ i: Int) -> Int {
            let c = s[i]
            if !short || isVowel(c) || c == ch(s, i - 1) || c == ch(s, i + 1) { return 1 }
            return 2
        }
        var prev2 = [Int](repeating: 0, count: lb + 1), prev = prev2, cur = prev2
        for j in stride(from: 1, through: lb, by: 1) { prev[j] = prev[j - 1] + indel(b, j - 1) }
        for i in stride(from: 1, through: la, by: 1) {
            cur[0] = prev[0] + indel(a, i - 1)
            var low = cur[0]
            let ca = a[i - 1]
            for j in stride(from: 1, through: lb, by: 1) {
                let cb = b[j - 1]
                let sub = ca == cb ? 0 : (isVowel(ca) && isVowel(cb)) || (nearKey[ca]?.contains(cb) ?? false) ? 1 : 2
                var v = prev[j - 1] + sub
                let d = prev[j] + indel(a, i - 1); if d < v { v = d }
                let ins = cur[j - 1] + indel(b, j - 1); if ins < v { v = ins }
                if i > 1 && j > 1 && ca == b[j - 2] && a[i - 2] == cb && prev2[j - 2] + 1 < v { v = prev2[j - 2] + 1 }
                cur[j] = v
                if v < low { low = v }
            }
            if low > max { return max + 1 }
            (prev2, prev, cur) = (prev, cur, prev2)
        }
        return prev[lb]
    }

    static func gentle(_ a: [UInt8], _ b: [UInt8]) -> Bool {
        if a.count == b.count {
            var diff: [Int] = []
            for i in 0..<a.count where a[i] != b[i] { diff.append(i) }
            if diff.count == 2 && diff[1] == diff[0] + 1 && a[diff[0]] == b[diff[1]] && a[diff[1]] == b[diff[0]] { return true }
            return diff.count == 1 && isVowel(a[diff[0]]) && isVowel(b[diff[0]])
        }
        let s = a.count > b.count ? a : b, l = a.count > b.count ? b : a
        if s.count != l.count + 1 { return false }
        for k in 0..<s.count {
            var cut = s; cut.remove(at: k)
            let prevSame = k > 0 && s[k] == s[k - 1], nextSame = k + 1 < s.count && s[k] == s[k + 1]
            if cut == l && (isVowel(s[k]) || prevSame || nextSame) { return true }
        }
        return false
    }

    func isName(_ w: String) -> Bool { let x = written(w); return x != w && x != x.uppercased() }
    static func within(_ a: [UInt8], _ b: [UInt8]) -> Bool {
        var j = 0
        for c in b where j < a.count { if c == a[j] { j += 1 } }
        return j == a.count
    }

    struct Cand { var w: String; var d: Int; var sub = false; var same = false; var pg = 0; var name = false; var n = 0; var split: [String]? = nil }

    static func better(_ a: Cand, _ b: Cand) -> Bool {
        if a.d != b.d { return a.d < b.d }
        if a.sub != b.sub { return a.sub }
        if a.same != b.same { return a.same }
        if a.name != b.name { return a.name }
        if a.pg != b.pg { return a.pg < b.pg }
        return a.n > b.n
    }

    /// The nearest site word to w, or a split into two (search.js nearSteps, scan and finish), kept once found.
    func nearest(_ w: String) -> Cand? {
        lock.lock()
        if let c = near[w] { lock.unlock(); return c }
        lock.unlock()
        let found = computeNearest(w)
        lock.lock(); near[w] = .some(found); lock.unlock()
        return found
    }

    private func computeNearest(_ w: String) -> Cand? {
        let wb = Array(w.utf8)
        let max = wb.count >= 8 ? 2 : 1
        var best: Cand?
        var alts: [([UInt8], Int)] = [(wb, 0)]
        for k in 0..<wb.count {
            if k + 1 < wb.count && wb[k] == 112 && wb[k + 1] == 104 { alts.append((Array(wb[..<k]) + [102] + Array(wb[(k + 2)...]), 1)) }
            else if wb[k] == 102 { alts.append((Array(wb[..<k]) + [112, 104] + Array(wb[(k + 1)...]), 1)) }
        }
        for (x, extra) in alts {
            let firsts: [UInt8] = x.count > 1 && x[1] != x[0] ? [x[0], x[1]] : [x[0]]
            let short = x.count <= 5 && wordlike(x)
            let gentleOK = x.count >= 6
            for c in firsts {
                guard let lists = byLen[c] else { continue }
                var L = Swift.max(2, x.count - max)
                while L <= Swift.min(lists.count - 1, x.count + max) {
                    for v in lists[L] {
                        if c != x[0] && v[1] != x[0] { continue }
                        let d = Self.cost(x, v, max - extra, short: short) + extra
                        if d > max { continue }
                        let vs = String(decoding: v, as: UTF8.self)
                        if common(vs) && !(Self.gentle(x, v) && (gentleOK || x.count == v.count)) { continue }
                        let vv = vocab[vs]!
                        let cand = Cand(w: vs, d: d, sub: Self.within(wb, v), same: v.count == wb.count, pg: vv.pg, name: isName(vs), n: vv.n)
                        if best == nil || Self.better(cand, best!) { best = cand }
                    }
                    L += 1
                }
            }
        }
        return finish(w, best)
    }

    /// Two of the site's words run together ("searchme", "rainpoem").
    private func finish(_ w: String, _ best: Cand?) -> Cand? {
        let n = w.utf16.count
        if let b = best, b.d < 2 || b.name { return best }
        if n < 6 { return best }
        var split: Cand?
        let u = Array(w.utf16)
        for k in 2...(n - 2) {
            let a = SearchText.str(Array(u[..<k])), b = SearchText.str(Array(u[k...]))
            guard let va = vocab[a], let vb = vocab[b] else { continue }
            let ca = common(a), cb = common(b), sc = min(va.n, vb.n)
            if let s = split, sc <= s.n { continue }
            let ok = besides(a, b, ca && cb, false) || (!ca && !cb && besides(a, b, false, true))
            if ok { split = Cand(w: a + " " + b, d: 1, n: sc, split: [a, b]) }
        }
        return split ?? best
    }

    private func besides(_ a: String, _ b: String, _ headsOnly: Bool, _ anyOrder: Bool) -> Bool {
        let pa = post[a] ?? [], pb = post[b] ?? []
        let list = pa.count < pb.count ? pa : pb
        var seen = Set<Int>()
        for li in list {
            let l = lines[li]
            if seen.contains(li) || (headsOnly && !l.head && !l.card) { continue }
            seen.insert(li)
            let t = l.toks
            if anyOrder {
                if t.contains(where: { $0.w == a }) && t.contains(where: { $0.w == b }) { return true }
                continue
            }
            if t.count > 1 { for j in 0..<(t.count - 1) where t[j].w == a && t[j + 1].w == b { return true } }
        }
        if anyOrder { return false }
        for p in pagesInt where p.otoks.count > 1 {
            for q in 0..<(p.otoks.count - 1) where p.otoks[q] == a && p.otoks[q + 1] == b { return true }
        }
        return false
    }

    // ---- rule 4: the query
    struct QTok { var w: String; var end: Bool; var at: Int; var orig: String }
    struct Parsed {
        var toks: [QTok]; var phrases: [[String]]; var typing: Bool; var last: String; var only1: Bool; var chars: Int
        var seq: [String]; var count: Int
    }

    /// Markup becomes spaces of the same length: a tag (or an unfinished one at the end), and an entity.
    static func clean(_ q: U16) -> U16 {
        var s = q
        var i = 0
        while i < s.count {
            if s[i] == 0x3C {
                var j = i + 1
                while j < s.count && s[j] != 0x3C && s[j] != 0x3E { j += 1 }
                if j == s.count { for k in i..<j { s[k] = 0x20 }; i = j; continue }
                if s[j] == 0x3E { for k in i...j { s[k] = 0x20 }; i = j + 1; continue }
            }
            i += 1
        }
        func alnum(_ c: UInt16) -> Bool { (c >= 48 && c <= 57) || (c >= 97 && c <= 122) || (c >= 65 && c <= 90) }
        i = 0
        while i < s.count {
            if s[i] == 0x26 {
                var j = i + 1
                if j < s.count && s[j] == 0x23 { j += 1 }
                let st = j
                while j < s.count && alnum(s[j]) { j += 1 }
                if j > st && j < s.count && s[j] == 0x3B { for k in i...j { s[k] = 0x20 }; i = j + 1; continue }
            }
            i += 1
        }
        return s
    }

    func parse(_ q0: String) -> Parsed {
        let q0u = Array(q0.utf16)
        let q = Self.clean(q0u)
        let f = SearchText.fold(q)
        var toks: [QTok] = [], phrases: [[String]] = [], seq: [String] = []
        // search.js keeps the words seen in a plain object, so "constructor" counts as seen already
        var seen: Set<String> = ["constructor"]
        var i = 0
        while i < f.count {
            if f[i] != 0x22 { i += 1; continue }
            var j = i + 1
            while j < f.count && f[j] != 0x22 { j += 1 }
            let ph = SearchText.tokens(Array(f[(i + 1)..<j])).map(\.w)
            if ph.count > 1 { phrases.append(ph) }
            i = j + 1
        }
        var last: QTok?
        for (s, e) in SearchText.runs(f, joiners: [0x27, 0x2E, 0x2D]) {
            let raw = f[s..<e]
            let end = e == f.count
            var parts: [String] = []
            var piece = ArraySlice<UInt16>()
            var start = s
            for k in s...e {
                if k == e || f[k] == 0x2E || f[k] == 0x2D {
                    piece = f[start..<k]
                    let n = SearchText.norm(piece)
                    if !n.isEmpty { parts.append(SearchText.str(n)) }
                    start = k + 1
                }
            }
            let joined = parts.joined()
            let dot = raw.contains(0x2E)
            if parts.count > 1 && !dot && (vocab[joined] != nil || (end && hasPrefix(joined))) { parts = [joined] }
            let num = parts.count > 1 && parts.contains(where: SearchText.isDigits)
            if parts.count == 1 && vocab[parts[0]] == nil, let lm = Self.lettersDigits(parts[0]) {
                parts = lm; phrases.append(lm)
            } else if parts.count > 1 && num { phrases.append(parts) }
            for (k, p) in parts.enumerated() {
                seq.append(p)
                let tk = QTok(w: p, end: end && k == parts.count - 1, at: s, orig: SearchText.str(q0u[s..<e]))
                last = tk
                if seen.contains(p) { continue }
                seen.insert(p)
                toks.append(tk)
            }
        }
        let typing = (last?.end ?? false) && !(q.last.map { SearchText.isSpace($0) || $0 == 0x22 } ?? false)
        let keep = toks.filter { $0.w.utf16.count > 1 || $0.w.utf8.contains(where: { $0 >= 48 && $0 <= 57 }) }
        return Parsed(toks: keep, phrases: phrases, typing: typing, last: typing ? last!.w : "", only1: !toks.isEmpty && keep.isEmpty,
                      chars: f.filter { !SearchText.isSpace($0) }.count, seq: seq, count: seq.count)
    }

    /// "gpt4": letters then digits, or digits then letters.
    static func lettersDigits(_ w: String) -> [String]? {
        let u = Array(w.utf8)
        guard !u.isEmpty else { return nil }
        func az(_ c: UInt8) -> Bool { c >= 97 && c <= 122 }
        func dg(_ c: UInt8) -> Bool { c >= 48 && c <= 57 }
        guard u.allSatisfy({ az($0) || dg($0) }) else { return nil }
        let firstAZ = az(u[0])
        guard let k = u.firstIndex(where: { firstAZ ? !az($0) : !dg($0) }) else { return nil }
        guard u[k...].allSatisfy(firstAZ ? dg : az) else { return nil }
        return [String(decoding: u[..<k], as: UTF8.self), String(decoding: u[k...], as: UTF8.self)]
    }

    func correctable(_ e: Term) -> Bool { e.words.isEmpty && SearchText.isAZ(e.w) && e.w.utf16.count >= 4 }

    struct Plan {
        var terms: [Term]; var phrases: [[String]]; var fixed: Bool; var shown: String; var lost: Int; var dropped: Int
        var words: Int; var only1: Bool; var chars: Int; var typing: Bool; var seq: String
    }

    /// search.js `needs` and `plan` together: the terms of a query.
    func plan(_ q: String, final: Bool, complete: Bool) -> Plan {
        var p = parse(q)
        var terms: [Term] = [], shown: [String] = [], fixed = false, dropped = 0, lost = 0
        var swap: [String: [String]] = [:]
        if complete { p.typing = false }
        for t in p.toks {
            let typing = p.typing && t.w == p.last
            var e = expand(t.w, typing, p.toks.count == 1)
            if typing && e.common && !e.prefix.isEmpty && p.toks.count == 1 && t.w.utf16.count <= 3 { e.words.remove(e.w); e.common = false }
            if correctable(e) {
                var n: Cand? = (!typing || final) ? nearest(t.w) : nil
                if n == nil && (!typing || final) {
                    for b in bases(t.w) where n == nil && b.utf16.count >= 4 { n = nearest(b) }
                }
                if let n {
                    fixed = true
                    for x in n.split ?? [n.w] {
                        var c = Term(w: x, words: Weights(), prefix: "", fixed: x, common: common(x))
                        c.words.set(x, Wt.fixed)
                        for y in stemOf[x].flatMap({ group[$0] }) ?? [] where y != x { c.words.set(y, Wt.fixedStem) }
                        terms.append(c)
                    }
                    shown.append(n.split.map { $0.map(written).joined(separator: " ") } ?? written(n.w))
                    swap[t.w] = n.split ?? [n.w]
                    continue
                }
                if typing && !final { dropped += 1; swap[t.w] = []; continue }
                lost += 1
                swap[t.w] = []
                continue
            }
            terms.append(e)
            var bestW = vocab[t.w] != nil ? t.w : "", bw = 0.0
            if bestW.isEmpty { for (x, v) in e.words.ordered where v > bw { bw = v; bestW = x } }
            shown.append(!bestW.isEmpty && (vocab[t.w] != nil || bw >= Wt.stem) ? written(bestW) : t.orig)
        }
        var seq: [String] = []
        for w in p.seq { seq.append(contentsOf: swap[w] ?? [w]) }
        return Plan(terms: terms, phrases: p.phrases, fixed: fixed, shown: shown.joined(separator: " "), lost: lost, dropped: dropped,
                    words: p.count, only1: p.only1, chars: p.chars, typing: p.typing, seq: seq.joined(separator: " "))
    }

    /// The places a text's words match, merged, in UTF-16 units of the text.
    func spans(_ f: U16, _ pl: Plan) -> [(Int, Int)] {
        var out: [(Int, Int)] = []
        let t = SearchText.tokens(f)
        for k in t {
            for tm in pl.terms where (tm.words[k.w] ?? 0) > 0 || (!tm.prefix.isEmpty && SearchText.starts(k.w, tm.prefix)) {
                out.append((k.s, k.e)); break
            }
        }
        for ph in pl.phrases where ph.count <= t.count {
            for i in 0...(t.count - ph.count) {
                var ok = true
                for j in 0..<ph.count where ok { ok = t[i + j].w == ph[j] }
                if ok { out.append((t[i].s, t[i + ph.count - 1].e)) }
            }
        }
        out.sort { $0.0 != $1.0 ? $0.0 < $1.0 : $0.1 > $1.1 }
        var merged: [(Int, Int)] = []
        for s in out {
            if let last = merged.last, s.0 <= last.1 { merged[merged.count - 1].1 = Swift.max(last.1, s.1) } else { merged.append(s) }
        }
        return merged
    }

    func hasPhrase(_ l: Line, _ ph: [String]) -> Bool {
        let t = l.toks
        guard ph.count <= t.count else { return false }
        for i in 0...(t.count - ph.count) {
            var ok = true
            for j in 0..<ph.count where ok { ok = t[i + j].w == ph[j] }
            if ok { return true }
        }
        return false
    }

    // ---- rules 7 to 9: scoring, what shows, and the order
    enum K { static let head = 3.0, card = 2.0, line = 1.0, title = 1.5, k1 = 1.2, b = 0.75, lineW = 0.5, adj = 1.5, quiet = 0.1, quietLine = 0.35, plain = 0.75 }

    struct Hit { var l: Int; var s: Double; var n: Int; var all: Int; var rs = 0.0 }
    struct Group {
        var p: Int; var hits: [Hit] = []; var score = 0.0; var bonus: Double; var named = false; var tier = 0; var exact = false
        var whole = false; var total = 0.0
    }
    struct Scored { var groups: [Group]; var all: Bool; var whole: Bool; var T: Int }

    func score(_ pl: Plan) -> Scored {
        let terms = pl.terms, N = Double(recLen.count), nT = terms.count
        let commonOnly = terms.allSatisfy(\.common)
        let decides = terms.map { commonOnly || !$0.common }
        let imp = decides.map { $0 ? 1 : K.quiet }
        let impL = decides.map { $0 ? 1 : K.quietLine }
        let T = decides.filter { $0 }.count
        var recTf: [[Int: Double]] = [], idf: [Double] = [], touched: [Int] = []
        var hits = [[Float]](repeating: [Float](repeating: 0, count: lines.count), count: nT)
        var mark = [Bool](repeating: false, count: lines.count)
        for (ti, t) in terms.enumerated() {
            var tf: [Int: Double] = [:]
            var df = 0
            for (w, wt) in t.words.ordered {
                for li in post[w] ?? [] {
                    let l = lines[li], r = l.rec
                    if tf[r] == nil { tf[r] = 0; df += 1 }
                    tf[r]! += wt * (l.head ? K.head : l.card ? K.card : K.line)
                    if hits[ti][li] < Float(wt) { hits[ti][li] = Float(wt) }
                    if !mark[li] { mark[li] = true; touched.append(li) }
                }
            }
            recTf.append(tf)
            idf.append(Foundation.log(1 + (N - Double(df) + 0.5) / (Double(df) + 0.5)))
        }
        var full = 0.0
        for i in 0..<nT where decides[i] { full += idf[i] }
        let titleHas: [[Double]] = pagesInt.map { p in
            terms.map { t in
                var best = 0.0
                for (w, wt) in t.words.ordered where p.tset.contains(w) && wt > best { best = wt }
                if best == 0 && !t.prefix.isEmpty && p.tset.contains(where: { SearchText.starts($0, t.prefix) }) { best = Wt.prefix }
                return best
            }
        }
        struct Rec { var rec: Int; var lines: [Hit] = []; var cov = 0.0; var strong = false; var score = 0.0 }
        var recs: [Int: Rec] = [:]
        for li in touched {
            let l = lines[li]
            var ok = true
            for ph in pl.phrases where ok { ok = hasPhrase(l, ph) }
            if !ok { continue }
            var ls = 0.0, n = 0, all = 0
            let field = l.head ? K.head : l.card ? K.card : K.line
            for ti in 0..<nT {
                let hv = Double(hits[ti][li])
                if hv != 0 { ls += hv * field * idf[ti] * impL[ti]; all += 1; if decides[ti] { n += 1 } }
            }
            if n == 0 { continue }
            if commonOnly && n < T { continue }
            if all >= 2 { ls += K.adj * field * Double(pairs(l, terms)) }
            recs[l.rec, default: Rec(rec: l.rec)].lines.append(Hit(l: li, s: ls, n: n, all: all))
        }
        var best = 0.0
        var list: [Rec] = []
        for k in recs.keys.sorted() {
            var R = recs[k]!
            let rec = R.rec
            var cov = 0.0, sc = 0.0
            for t2 in 0..<nT {
                let tf2 = recTf[t2][rec] ?? 0
                if tf2 != 0 {
                    sc += imp[t2] * idf[t2] * tf2 * (K.k1 + 1) / (tf2 + K.k1 * (1 - K.b + K.b * Double(recLen[rec]) / avg))
                }
                if decides[t2] && (tf2 != 0 || titleHas[recPage[rec]][t2] != 0) { cov += idf[t2] }
            }
            var lineBest = 0.0, strong = false
            for x in R.lines {
                if x.s > lineBest { lineBest = x.s }
                if nT >= 3 && x.all * 3 >= nT * 2 { strong = true }
            }
            R.cov = cov; R.strong = strong; R.score = sc + K.lineW * lineBest
            if cov > best { best = cov }
            list.append(R)
        }
        var named: [(p: Int, cov: Double)] = []
        if pl.phrases.isEmpty {
            for p in pagesInt {
                var c = 0.0
                for (ti, h) in titleHas[p.order].enumerated() where h != 0 && decides[ti] { c += idf[ti] }
                if c != 0 { named.append((p.order, c)); if c > best { best = c } }
            }
        }
        if best == 0 { return Scored(groups: [], all: false, whole: false, T: T) }
        let eps = 1e-9
        var groups: [Group] = []
        var at: [Int: Int] = [:]
        func page(_ p: Int) -> Int {
            if let g = at[p] { return g }
            var bonus = 0.0
            for (ti, h) in titleHas[p].enumerated() where h != 0 { bonus += K.title * idf[ti] * imp[ti] * h }
            groups.append(Group(p: p, bonus: bonus))
            at[p] = groups.count - 1
            return groups.count - 1
        }
        func strongIn(_ li: Int) -> Bool {
            for ti in 0..<nT {
                let hv = Double(hits[ti][li])
                if decides[ti] && !(hv >= Wt.variant - 1e-6 || abs(hv - Wt.fixed) < 1e-6) { return false }
            }
            return true
        }
        for R in list {
            if R.cov < best - eps && !R.strong { continue }
            let g = page(recPage[R.rec])
            if R.score > groups[g].score { groups[g].score = R.score }
            for var x in R.lines {
                x.rs = R.score
                groups[g].hits.append(x)
                let l = lines[x.l]
                if (l.head || l.card) && x.n == T && strongIn(x.l) { groups[g].tier = 1 }
                if (l.head || l.card) && !pl.seq.isEmpty && l.sw == pl.seq { groups[g].exact = true }
            }
        }
        for x in named where x.cov >= best - eps { _ = page(x.p) }
        for gi in groups.indices {
            var g = groups[gi]
            g.hits.sort { a, b in
                let fa = a.n == T, fb = b.n == T
                if fa != fb { return fa }
                if a.rs != b.rs { return a.rs > b.rs }
                if a.s != b.s { return a.s > b.s }
                return lines[a.l].n < lines[b.l].n
            }
            g.whole = !g.hits.isEmpty && g.hits[0].n == T
            var seenT = Set<U16>()
            g.hits = g.hits.filter { seenT.insert(lines[$0.l].key).inserted }
            let p = pagesInt[g.p]
            if !pl.seq.isEmpty && p.otoks.joined(separator: " ") == pl.seq { g.exact = true }
            g.total = (g.score + g.bonus) * (p.kind == "page" ? K.plain : 1)
            g.named = T > 0 && terms.indices.allSatisfy { ti in
                if !decides[ti] { return true }
                let t = terms[ti]
                for (w, wt) in t.words.ordered where p.oset.contains(w) && (wt >= Wt.variant || wt == Wt.fixed) { return true }
                if !t.prefix.isEmpty && (t.words[t.prefix] ?? 0) == 0 && p.oset.contains(where: { SearchText.starts($0, t.prefix) }) { return true }
                return false
            }
            groups[gi] = g
        }
        groups.sort { a, b in
            if a.exact != b.exact { return a.exact }
            if a.named != b.named { return a.named }
            if a.tier != b.tier { return a.tier > b.tier }
            if a.whole != b.whole { return a.whole }
            if a.total != b.total { return a.total > b.total }
            return a.p < b.p
        }
        let whole = groups.contains { $0.hits.contains { $0.n == T } }
        return Scored(groups: groups, all: best >= full - eps, whole: whole, T: T)
    }

    /// How many neighbouring pairs of the query's words stand side by side, in order, in the line.
    func pairs(_ l: Line, _ terms: [Term]) -> Int {
        let at: [Int] = l.toks.map { k in
            for (i, t) in terms.enumerated() where (t.words[k.w] ?? 0) > 0 || (!t.prefix.isEmpty && SearchText.starts(k.w, t.prefix)) { return i }
            return -1
        }
        var n = 0
        var seen = Set<Int>()
        if at.count > 1 { for j in 0..<(at.count - 1) where at[j] >= 0 && at[j + 1] == at[j] + 1 && !seen.contains(at[j]) { seen.insert(at[j]); n += 1 } }
        return n
    }

    // ---- the public search: rule 4's passes and rule 10's lines, as the website's run and draw

    public func search(_ input: String, pass: SearchPass = .entered) -> SearchResults {
        let query = input.precomposedStringWithCanonicalMapping
        let final = pass != .typing, complete = pass == .entered
        let f = SearchText.fold(query)
        if f.filter({ !SearchText.isSpace($0) }).count < 2 { return .empty }
        let pl = plan(query, final: final, complete: complete)
        if !final && pl.terms.isEmpty { return SearchResults(groups: [], total: 0, status: .quiet) }
        let r = pl.terms.isEmpty ? Scored(groups: [], all: false, whole: false, T: 0) : score(pl)
        if !final && r.groups.isEmpty { return SearchResults(groups: [], total: 0, status: .quiet) }
        let total = r.groups.reduce(0) { $0 + max(1, $1.hits.count) }
        if total == 0 { return SearchResults(groups: [], total: 0, status: .noMatch(severalWords: pl.words > 1 || !pl.phrases.isEmpty)) }
        let correction = pl.fixed ? pl.shown : nil
        var partial: SearchPartial?
        if final {
            if pl.lost > 0 { partial = .mostWords }
            else if r.T >= 2 { partial = !r.all ? .mostWords : !r.whole ? .chaptersOnly : nil }
        }
        let groups = r.groups.map { g -> SearchGroup in
            let p = pagesInt[g.p]
            return SearchGroup(page: pages[g.p], hits: g.hits.map { h in
                let l = lines[h.l]
                return SearchHit(line: publicLine(l, p), spans: Self.scalarSpans(l.t, spans(l.f, pl)),
                                 whole: h.n == r.T, score: h.rs)
            }, titleSpans: Self.scalarSpans(p.title, spans(p.ftitle, pl)), contextSpans: Self.scalarSpans(p.context, spans(p.fcontext, pl)),
            named: g.named)
        }
        return SearchResults(groups: groups, total: total, status: .results(total: total, correction: correction, partial: partial))
    }

    private func publicLine(_ l: Line, _ p: Page) -> SearchLine {
        let ch = l.ch.map { p.heads[$0] }
        return SearchLine(text: l.t, isHeading: l.head, isCard: l.card, chapter: ch?.t, chapterFragment: ch?.link,
                          fragment: l.frag, headingID: l.headingID, place: l.n)
    }

    /// UTF-16 places to Unicode scalar places, for the app's marking.
    static func scalarSpans(_ text: String, _ sp: [(Int, Int)]) -> [MatchSpan] {
        guard !sp.isEmpty else { return [] }
        var map: [Int] = []
        map.reserveCapacity(text.utf16.count + 1)
        var k = 0
        if text.utf8.elementsEqual(text.precomposedStringWithCanonicalMapping.utf8) {
            for s in text.unicodeScalars { map.append(k); if s.value > 0xFFFF { map.append(k) }; k += 1 }
        } else {
            // A composed matching unit can represent several original scalars.
            // Walk complete characters so the highlight includes their accents.
            for character in text {
                let raw = String(character)
                let width = raw.precomposedStringWithCanonicalMapping.utf16.count
                map.append(contentsOf: repeatElement(k, count: width))
                k += raw.unicodeScalars.count
            }
        }
        map.append(k)
        return sp.map { MatchSpan(start: map[min($0.0, map.count - 1)], end: map[min($0.1, map.count - 1)]) }
    }

    /// JavaScript's order of an object's keys: whole-number keys first, ascending, then the rest as inserted.
    static func jsOrder(_ keys: [String]) -> [String] {
        let idx = keys.filter(Weights.isIndex).sorted { UInt64($0)! < UInt64($1)! }
        return idx + keys.filter { !Weights.isIndex($0) }
    }
}

/// A query word's site words with their weights, kept in the order a JavaScript object keeps its keys.
struct Weights: Sendable {
    private var map: [String: Double] = [:]
    private var index: [String] = []
    private var rest: [String] = []
    subscript(k: String) -> Double? { map[k] }
    var isEmpty: Bool { map.isEmpty }
    mutating func set(_ k: String, _ v: Double) {
        if map[k] == nil { if Self.isIndex(k) { index.append(k) } else { rest.append(k) } }
        map[k] = v
    }
    mutating func remove(_ k: String) {
        guard map.removeValue(forKey: k) != nil else { return }
        index.removeAll { $0 == k }; rest.removeAll { $0 == k }
    }
    var ordered: [(String, Double)] {
        index.sorted { UInt64($0)! < UInt64($1)! }.map { ($0, map[$0]!) } + rest.map { ($0, map[$0]!) }
    }
    static func isIndex(_ k: String) -> Bool {
        guard SearchText.isDigits(k), k == "0" || !k.hasPrefix("0"), k.utf8.count <= 10, let v = UInt64(k) else { return false }
        return v < 4_294_967_295
    }
}
