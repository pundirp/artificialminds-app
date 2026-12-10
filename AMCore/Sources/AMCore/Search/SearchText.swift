import Foundation

/// Text as search.js sees it: UTF-16 code units, as a JavaScript string. Every place in a folded text is
/// the same place in the original (rule 1), so spans are found in the folded text and used on the original.
typealias U16 = [UInt16]

enum SearchText {
    /// Rule 1: folding. One UTF-16 unit in, one out.
    static func fold(_ s: String) -> U16 { fold(Array(s.utf16)) }

    static func fold(_ s: U16) -> U16 {
        var out = U16()
        out.reserveCapacity(s.count)
        for c in s {
            if let m = same[c] { out.append(m); continue }
            if c < 128 { out.append(c >= 65 && c <= 90 ? c + 32 : c); continue }
            if c >= 0xD800 && c <= 0xDFFF { out.append(c); continue }
            out.append(FoldCache.shared.fold(c))
        }
        return out
    }

    static let same: [UInt16: UInt16] = {
        var m: [UInt16: UInt16] = [:]
        for c: UInt16 in [0x2018, 0x2019, 0x201A, 0x201B, 0x2032, 0x00B4, 0x60] { m[c] = 0x27 }
        for c: UInt16 in [0x201C, 0x201D, 0x201E, 0x2033, 0x00AB, 0x00BB] { m[c] = 0x22 }
        for c: UInt16 in [0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212] { m[c] = 0x2D }
        for c: UInt16 in [0x00A0, 0x2009, 0x202F, 0x2007] { m[c] = 0x20 }
        return m
    }()

    /// JavaScript's `\s`.
    static func isSpace(_ c: UInt16) -> Bool {
        switch c {
        case 9...13, 32, 0xA0, 0x1680, 0x2000...0x200A, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF: return true
        default: return false
        }
    }

    /// Rule 2: a letter of a word: a to z, 0 to 9, U+00AA to U+1FFF, U+2070 to U+FFFF (surrogates included).
    static func isLetter(_ c: UInt16) -> Bool {
        (c >= 97 && c <= 122) || (c >= 48 && c <= 57) || (c >= 0xAA && c <= 0x1FFF) || c >= 0x2070
    }

    static let apostrophe: UInt16 = 0x27

    struct Token { var w: String; var s: Int; var e: Int }

    /// search.js `norm`: a final "'s" goes, then every apostrophe.
    static func norm(_ t: ArraySlice<UInt16>) -> U16 {
        var a = Array(t)
        if a.count >= 2 && a[a.count - 2] == apostrophe && a[a.count - 1] == 115 { a.removeLast(2) }
        a.removeAll { $0 == apostrophe }
        return a
    }

    /// Runs of letters joined by single `joiners` between letters (search.js TOKEN and QTOKEN).
    static func runs(_ f: U16, joiners: Set<UInt16>) -> [(Int, Int)] {
        var out: [(Int, Int)] = []
        var i = 0
        let n = f.count
        while i < n {
            if !isLetter(f[i]) { i += 1; continue }
            let s = i
            while i < n && isLetter(f[i]) { i += 1 }
            while i + 1 < n && joiners.contains(f[i]) && isLetter(f[i + 1]) {
                i += 1
                while i < n && isLetter(f[i]) { i += 1 }
            }
            out.append((s, i))
        }
        return out
    }

    /// search.js `tokens`: each word of a folded text with where it starts and ends.
    static func tokens(_ f: U16) -> [Token] {
        runs(f, joiners: [apostrophe]).compactMap { r in
            let w = norm(f[r.0..<r.1])
            return w.isEmpty ? nil : Token(w: str(w), s: r.0, e: r.1)
        }
    }

    static func str(_ u: U16) -> String { String(decoding: u, as: UTF16.self) }
    static func str(_ u: ArraySlice<UInt16>) -> String { String(decoding: u, as: UTF16.self) }

    static func isAZ(_ w: String) -> Bool { !w.isEmpty && w.utf8.allSatisfy { $0 >= 97 && $0 <= 122 } }
    static func isDigits(_ w: String) -> Bool { !w.isEmpty && w.utf8.allSatisfy { $0 >= 48 && $0 <= 57 } }

    /// JavaScript's `String.prototype.trim`.
    static func trim(_ f: U16) -> U16 {
        var a = 0, b = f.count
        while a < b && isSpace(f[a]) { a += 1 }
        while b > a && isSpace(f[b - 1]) { b -= 1 }
        return Array(f[a..<b])
    }

    /// JavaScript's `<` on strings: UTF-16 code unit order.
    static func less(_ a: String, _ b: String) -> Bool { a.utf16.lexicographicallyPrecedes(b.utf16) }
    static func starts(_ w: String, _ p: String) -> Bool { w.utf16.starts(with: p.utf16) }
    static func len(_ w: String) -> Int { w.utf16.count }

    /// search.js `directive` (rule 11): a text link to a sentence's first k words, with its prefix.
    static func directive(_ words: String, _ k: Int, _ pre: String) -> String {
        let w = words.components(separatedBy: " ")
        let part = k < 0 ? Array(w[min(1, w.count)..<min(w.count, 1 - k)]) : Array(w.prefix(k))
        return ":~:text=" + (pre.isEmpty ? "" : enc(pre) + "-,") + enc(part.joined(separator: " "))
    }

    static func enc(_ s: String) -> String {
        var allowed = CharacterSet()
        allowed.insert(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.!~*'()")
        return (s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s)
    }
}

/// The folding of characters past ASCII, worked out once each (NFD, marks U+0300 to U+036F dropped, lower case).
final class FoldCache: @unchecked Sendable {
    static let shared = FoldCache()
    private var table: [UInt16: UInt16] = [:]
    private let lock = NSLock()

    func fold(_ c: UInt16) -> UInt16 {
        lock.lock(); defer { lock.unlock() }
        if let v = table[c] { return v }
        let v = Self.compute(c)
        table[c] = v
        return v
    }

    static func compute(_ c: UInt16) -> UInt16 {
        guard let sc = Unicode.Scalar(UInt32(c)) else { return c }
        let ch = String(Character(sc))
        let d = ch.decomposedStringWithCanonicalMapping.unicodeScalars.filter { !($0.value >= 0x300 && $0.value <= 0x36F) }
        let dl = Array(String(String.UnicodeScalarView(d)).lowercased().utf16)
        if dl.count == 1 { return dl[0] }
        let l = Array(ch.lowercased().utf16)
        return l.count == 1 ? l[0] : c
    }
}
