import Foundation

/// The website's search index, `search-index.json` (web2 notes, s1-search, "The index"):
/// `{"v":1,"pieces":[{id, t, u, k, n?, of?, l?, h: [[words, anchor, 1?]], s: [[words, heading, k]]}]}`.
/// Read leniently like `app.json`: unknown fields are ignored, a malformed page is skipped.
public struct SearchIndex: Sendable, Equatable {
    public static let supportedVersion = 1

    public struct Heading: Sendable, Equatable {
        public var text: String
        /// An element id, or a `:~:text=` directive when the heading has no id.
        public var anchor: String
        /// A chapter the site map lists.
        public var isChapter: Bool
    }

    public struct Sentence: Sendable, Equatable {
        public var text: String
        /// Index into `headings`, or -1.
        public var heading: Int
        /// How many of the first words make a unique text link (0: link to the heading).
        public var linkWords: Int
    }

    public struct Page: Sendable, Equatable {
        public var id: String
        public var title: String
        public var url: URL
        /// essay, experiment or pictures.
        public var kind: String
        public var number: String?
        public var parent: String?
        public var label: String?
        public var headings: [Heading]
        public var sentences: [Sentence]
    }

    public var version: Int
    public var pages: [Page]

    public enum Failure: Error, Equatable { case notJSON, unsupportedVersion(Int), empty }

    public static func decode(_ data: Data, site: URL = SiteURL.root) throws -> SearchIndex {
        guard let top = try? JSONDecoder().decode(JSONValue.self, from: data) else { throw Failure.notJSON }
        let v = top["v"]?.int ?? 0
        guard v == supportedVersion else { throw Failure.unsupportedVersion(v) }
        var pages: [Page] = []
        for p in top["pieces"]?.array ?? [] {
            guard let id = p["id"]?.text, let t = p["t"]?.string, let u = p["u"]?.string,
                  let url = URL(string: u, relativeTo: site)?.absoluteURL else { continue }
            let heads: [Heading] = (p["h"]?.array ?? []).compactMap { h in
                guard let a = h.array, a.count >= 2, let text = a[0].string else { return nil }
                return Heading(text: text, anchor: a[1].string ?? "", isChapter: a.count > 2 && a[2].int == 1)
            }
            let sents: [Sentence] = (p["s"]?.array ?? []).compactMap { s in
                guard let a = s.array, a.count >= 2, let text = a[0].string else { return nil }
                return Sentence(text: text, heading: a[1].int ?? -1, linkWords: a.count > 2 ? (a[2].int ?? 0) : 0)
            }
            pages.append(Page(id: id, title: t, url: url, kind: p["k"]?.string ?? "essay", number: p["n"]?.text,
                              parent: p["of"]?.text, label: p["l"]?.string, headings: heads, sentences: sents))
        }
        guard !pages.isEmpty else { throw Failure.empty }
        return SearchIndex(version: v, pages: pages)
    }
}
