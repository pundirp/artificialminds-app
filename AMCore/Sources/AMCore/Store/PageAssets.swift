import Foundation

/// The files a page loads from the site: its pictures (src and every srcset candidate, posters, sources), its
/// style sheets and scripts, and the fonts and pictures a style sheet names with url(). Only addresses on the
/// site; data:, blob:, fragments and other hosts are left out. The index does not list a page's files yet
/// (`files`, NOTES findings 4), so the app learns them from each page it stores, and keeps them with the page.
public enum PageAssets {
    public static func fromHTML(_ html: String, page: URL) -> [URL] {
        var out: [String] = []
        let tags = tags(in: html)
        // Attributes that hold one address.
        for attr in ["src", "poster", "data-full", "data-layers"] {
            out += values(of: attr, in: tags, tagFilter: attr == "src" ? ["img", "script", "source", "video", "audio"] : nil)
        }
        // srcset: every candidate. Any white space separates a candidate's address from its size; isWhitespace also
        // covers a CR LF line break, which Swift reads as one Character ("\r\n" != "\n").
        for set in values(of: "srcset", in: tags, tagFilter: nil) {
            for cand in set.split(separator: ",") {
                if let u = cand.split(whereSeparator: { $0.isWhitespace }).first { out.append(String(u)) }
            }
        }
        // Style sheets (not icons, canonical or licence links).
        for tag in tags where tagName(tag) == "link" && tag.lowercased().contains("stylesheet") {
            if let h = attribute("href", in: tag) { out.append(h) }
        }
        out += fromCSSText(html)
        return resolve(out, base: page)
    }

    public static func fromCSS(_ css: String, sheet: URL) -> [URL] { resolve(fromCSSText(css), base: sheet) }

    static func fromCSSText(_ css: String) -> [String] {
        matches(#"url\(\s*['"]?([^'")]+)['"]?\s*\)"#, in: css, group: 1)
    }

    static func resolve(_ raw: [String], base: URL) -> [URL] {
        var seen = Set<String>(), urls: [URL] = []
        for r in raw {
            let s = r.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "&amp;", with: "&")
            if s.isEmpty || s.hasPrefix("#") || s.hasPrefix("data:") || s.hasPrefix("blob:") || s.hasPrefix("javascript:") { continue }
            guard let u = URL(string: s, relativeTo: base)?.absoluteURL ?? URL(string: s.replacingOccurrences(of: " ", with: "%20"), relativeTo: base)?.absoluteURL else { continue }
            guard SiteURL.isOwn(u), u.scheme == "https" || u.scheme == SiteURL.scheme else { continue }
            var c = URLComponents(url: u, resolvingAgainstBaseURL: true)
            c?.fragment = nil
            c?.scheme = "https"
            guard let clean = c?.url else { continue }
            let k = SiteURL.key(clean)
            if seen.insert(k).inserted { urls.append(clean) }
        }
        return urls
    }

    /// Every start tag, whole. A quoted attribute value is read as one piece, so a ">" inside it (alt="a -> b")
    /// does not end the tag. Possessive quantifiers keep a tag with a stray quote from backtracking at length.
    static func tags(in html: String) -> [String] {
        matches(#"<[a-zA-Z](?:[^>"']++|"[^"]*+"|'[^']*+')*+>"#, in: html)
    }

    static func tagName(_ tag: String) -> String {
        tag.dropFirst().prefix { $0.isLetter || $0.isNumber || $0 == "-" }.lowercased()
    }

    static func values(of attr: String, in tags: [String], tagFilter: [String]?) -> [String] {
        var out: [String] = []
        for tag in tags {
            if let f = tagFilter, !f.contains(tagName(tag)) { continue }
            if let v = attribute(attr, in: tag) { out.append(v) }
        }
        return out
    }

    static func attribute(_ name: String, in tag: String) -> String? {
        matches(#"(?:\s|^)"# + name + #"\s*=\s*(?:"([^"]*)"|'([^']*)')"#, in: tag, group: 1, alt: 2).first
    }

    static func matches(_ pattern: String, in text: String, group: Int = 0, alt: Int? = nil) -> [String] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        let ns = text as NSString
        return re.matches(in: text, range: NSRange(location: 0, length: ns.length)).compactMap { m in
            for g in [group, alt].compactMap({ $0 }) where g < m.numberOfRanges {
                let r = m.range(at: g)
                if r.location != NSNotFound { return ns.substring(with: r) }
            }
            return nil
        }
    }
}
