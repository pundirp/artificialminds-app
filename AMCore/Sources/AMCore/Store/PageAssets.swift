import Foundation

/// The files a page loads from the site: its pictures (src and every srcset candidate, posters, sources, SVG
/// <image>/<feImage> href and an external <use href="file#id">), its style sheets and scripts, and the fonts and
/// pictures its CSS names with url(): in <style> blocks and style="" attributes only, never in a script (a JS
/// function named url) or an @supports test (`@supports (mask: url(a.png))` loads nothing). Only addresses on the
/// site; data:, blob:, fragments and other hosts are left out. The index does not list a page's files yet
/// (`files`, NOTES findings 4), so the app learns them from each page it stores, and keeps them with the page.
public enum PageAssets {
    public static func fromHTML(_ html: String, page: URL) -> [URL] {
        var out: [String] = []
        let tags = tags(in: html)
        // Attributes that hold one address.
        // A value of digits alone is no address: a number that opens into its digits holds them in data-full (the site,
        // 24 December 2026).
        for attr in ["src", "poster", "data-full", "data-layers"] {
            out += values(of: attr, in: tags, tagFilter: attr == "src" ? ["img", "script", "source", "video", "audio"] : nil)
                .filter { !($0.allSatisfy(\.isNumber) && attr == "data-full") }
                .filter { !$0.contains("'+") && !$0.contains("+'") }     // put together by a script: '<img src="c08-'+name+'.webp">'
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
        // SVG pictures: <image>/<feImage> href or xlink:href, and <use> of a symbol in another file. A same-page
        // <use href="#id"> starts with "#" and resolve() leaves it out; "file.svg#id" keeps file.svg.
        for tag in tags where ["image", "feimage", "use"].contains(tagName(tag)) {
            for attr in ["href", "xlink:href"] { if let h = attribute(attr, in: tag) { out.append(h) } }
        }
        // CSS: only where the page has CSS.
        for block in matches(#"<style\b[^>]*>(.*?)</style\s*>"#, in: html, group: 1, dotAll: true) { out += fromCSSText(block) }
        for style in values(of: "style", in: tags, tagFilter: nil) {
            out += fromCSSText(style.replacingOccurrences(of: "&quot;", with: "\"").replacingOccurrences(of: "&#39;", with: "'"))
        }
        return resolve(out, base: page)
    }

    public static func fromCSS(_ css: String, sheet: URL) -> [URL] { resolve(fromCSSText(css), base: sheet) }

    /// url() in CSS text, leaving out an @supports condition: it is a feature test, not a load.
    static func fromCSSText(_ css: String) -> [String] {
        var text = css
        if text.range(of: "@supports", options: .caseInsensitive) != nil {
            text = replacing(#"@supports[^{;]*"#, in: text, with: "")
        }
        return matches(#"url\(\s*['"]?([^'")]+)['"]?\s*\)"#, in: text, group: 1)
    }

    static func replacing(_ pattern: String, in text: String, with template: String) -> String {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return text }
        return re.stringByReplacingMatches(in: text, range: NSRange(location: 0, length: (text as NSString).length), withTemplate: template)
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

    static func matches(_ pattern: String, in text: String, group: Int = 0, alt: Int? = nil, dotAll: Bool = false) -> [String] {
        let options: NSRegularExpression.Options = dotAll ? [.caseInsensitive, .dotMatchesLineSeparators] : [.caseInsensitive]
        guard let re = try? NSRegularExpression(pattern: pattern, options: options) else { return [] }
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
