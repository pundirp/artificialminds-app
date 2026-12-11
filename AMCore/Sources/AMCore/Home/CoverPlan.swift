import Foundation

/// Where a page sets its title and its lead picture, so the reader's cover can hold them in exactly that place
/// while the page arrives, and nothing moves at the hand-over (mock round 9, "The seam"). From Starter/covers.json
/// (tools/covers.py, the mock's measurements) until the index carries a `cover` field. Boxes are in points from the
/// page's own top left, before the app's top inset is added.
public struct CoverPlan: Sendable, Equatable {
    public struct Box: Sendable, Equatable {
        public var x, y, w, h: Double
        public init(x: Double, y: Double, w: Double, h: Double) { self.x = x; self.y = y; self.w = w; self.h = h }
    }
    public struct TitlePart: Sendable, Equatable {
        public var box: Box
        public var fontSize: Double
        public var lineHeight: Double
        /// CSS letter-spacing in points, and whether the title is centred (sitting 10: the cover sets the title
        /// with the page's own type, so nothing moves at the hand-over).
        public var letterSpacing: Double = 0
        public var centered: Bool = false
    }
    public struct Placement: Sendable, Equatable {
        public var title: [TitlePart]
        public var picture: Box?
        public var pictureURL: URL?
    }
    struct Sample: Sendable, Equatable { var fw: Double; var placement: Placement }

    var pages: [String: (title: String?, samples: [Sample])] = [:]
    public static func == (a: CoverPlan, b: CoverPlan) -> Bool { a.pages.keys == b.pages.keys }

    public init() {}

    public static func decode(_ data: Data) throws -> CoverPlan {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let pages = root["pages"] as? [String: Any] else { throw IndexError.notJSON }
        var plan = CoverPlan()
        for (address, v) in pages {
            guard let u = URL(string: address), let page = v as? [String: Any] else { continue }
            var samples: [Sample] = []
            for case let a as [String: Any] in page["at"] as? [Any] ?? [] {
                guard let fw = HomeArt.num(a["fw"]) else { continue }
                let title: [TitlePart] = (a["ti"] as? [Any] ?? []).compactMap { t in
                    guard let r = t as? [Any] else { return nil }
                    let n = r.compactMap(HomeArt.num)
                    guard n.count == 6 else { return nil }
                    return TitlePart(box: Box(x: n[0], y: n[1], w: n[2], h: n[3]), fontSize: n[4], lineHeight: n[5],
                                     letterSpacing: HomeArt.num(a["ls"]) ?? 0, centered: (a["al"] as? String) == "c")
                }
                let p = HomeArt.box(a["p"]).map { Box(x: $0[0], y: $0[1], w: $0[2], h: $0[3]) }
                samples.append(Sample(fw: fw, placement: Placement(title: title, picture: p,
                                                                   pictureURL: (a["src"] as? String).flatMap(URL.init(string:)))))
            }
            plan.pages[SiteURL.key(u)] = (page["title"] as? String, samples.sorted { $0.fw < $1.fw })
        }
        return plan
    }

    /// The placement at a reader width: the measured sample at that width, or a mix of the two around it when
    /// both have the same number of title parts and a picture alike; otherwise the nearest sample. Outside the
    /// measured widths, nil (the cover then uses its plain layout).
    public func placement(for page: URL, width: Double) -> Placement? {
        guard let s = pages[SiteURL.key(page)]?.samples, let first = s.first, let last = s.last,
              width >= first.fw - 0.5, width <= last.fw + 0.5 else { return nil }
        if let exact = s.first(where: { abs($0.fw - width) < 0.5 }) { return exact.placement }
        guard let hi = s.firstIndex(where: { $0.fw > width }), hi > 0 else { return nil }
        let a = s[hi - 1], b = s[hi]
        let f = (width - a.fw) / (b.fw - a.fw)
        guard a.placement.title.count == b.placement.title.count,
              (a.placement.picture == nil) == (b.placement.picture == nil) else { return f < 0.5 ? a.placement : b.placement }
        func mix(_ x: Double, _ y: Double) -> Double { x + (y - x) * f }
        func mixBox(_ p: Box, _ q: Box) -> Box { Box(x: mix(p.x, q.x), y: mix(p.y, q.y), w: mix(p.w, q.w), h: mix(p.h, q.h)) }
        let title = zip(a.placement.title, b.placement.title).map { p, q in
            TitlePart(box: mixBox(p.box, q.box), fontSize: mix(p.fontSize, q.fontSize), lineHeight: mix(p.lineHeight, q.lineHeight),
                      letterSpacing: mix(p.letterSpacing, q.letterSpacing), centered: (f < 0.5 ? p : q).centered)
        }
        let pic = a.placement.picture.flatMap { p in b.placement.picture.map { mixBox(p, $0) } }
        return Placement(title: title, picture: pic, pictureURL: (f < 0.5 ? a : b).placement.pictureURL)
    }

    public func title(for page: URL) -> String? { pages[SiteURL.key(page)]?.title ?? nil }
}
