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
        /// The page sets `text-wrap: balance` on it; without that its lines are filled one after the other.
        public var balanced: Bool = true
    }
    public struct Picture: Sendable, Equatable {
        public var box: Box
        public var url: URL
    }
    public struct Placement: Sendable, Equatable {
        public var title: [TitlePart]
        public var picture: Box?
        public var pictureURL: URL?
        /// The pictures the page sets over the title after the first: A Talking Machine's second drawing, A Likely
        /// Story's second hand.
        public var more: [Picture] = []
        public var soft: Soft?
    }
    /// Paper that the page lays over its picture, so that it fades out at its edges (A Likely Story).
    public struct Soft: Sendable, Equatable {
        public struct Edge: Sendable, Equatable {
            public var spread, blur: Double
            public init(spread: Double, blur: Double) { self.spread = spread; self.blur = blur }
        }
        public struct Stop: Sendable, Equatable {
            public var at, paper: Double
            public init(at: Double, paper: Double) { self.at = at; self.paper = paper }
        }
        /// From every edge in: CSS's inset shadow, how wide it is and how far it blurs.
        public var edges: [Edge]
        /// From the foot up: how much paper at each share of the height.
        public var foot: [Stop]
        public init(edges: [Edge], foot: [Stop]) { self.edges = edges; self.foot = foot }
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
            let balanced = (page["wrap"] as? String) != "n"
            for case let a as [String: Any] in page["at"] as? [Any] ?? [] {
                guard let fw = HomeArt.num(a["fw"]) else { continue }
                let title: [TitlePart] = (a["ti"] as? [Any] ?? []).compactMap { t in
                    guard let r = t as? [Any] else { return nil }
                    let n = r.compactMap(HomeArt.num)
                    guard n.count == 6 else { return nil }
                    return TitlePart(box: Box(x: n[0], y: n[1], w: n[2], h: n[3]), fontSize: n[4], lineHeight: n[5],
                                     letterSpacing: HomeArt.num(a["ls"]) ?? 0, centered: (a["al"] as? String) == "c", balanced: balanced)
                }
                let p = HomeArt.box(a["p"]).map { Box(x: $0[0], y: $0[1], w: $0[2], h: $0[3]) }
                let more: [Picture] = (a["more"] as? [Any] ?? []).compactMap { m in
                    guard let o = m as? [String: Any], let b = HomeArt.box(o["p"]),
                          let url = (o["src"] as? String).flatMap(URL.init(string:)) else { return nil }
                    return Picture(box: Box(x: b[0], y: b[1], w: b[2], h: b[3]), url: url)
                }
                let soft: Soft? = (a["soft"] as? [String: Any]).map { o in
                    let pairs = { (key: String) in (o[key] as? [Any] ?? []).compactMap { ($0 as? [Any])?.compactMap(HomeArt.num) }.filter { $0.count == 2 } }
                    return Soft(edges: pairs("edges").map { .init(spread: $0[0], blur: $0[1]) }, foot: pairs("foot").map { .init(at: $0[0], paper: $0[1]) })
                }
                samples.append(Sample(fw: fw, placement: Placement(title: title, picture: p,
                                                                   pictureURL: (a["src"] as? String).flatMap(URL.init(string:)), more: more, soft: soft)))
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
                      letterSpacing: mix(p.letterSpacing, q.letterSpacing), centered: (f < 0.5 ? p : q).centered,
                      balanced: p.balanced)
        }
        let pic = a.placement.picture.flatMap { p in b.placement.picture.map { mixBox(p, $0) } }
        var more = (f < 0.5 ? a : b).placement.more
        if a.placement.more.count == b.placement.more.count {
            for k in more.indices { more[k].box = mixBox(a.placement.more[k].box, b.placement.more[k].box) }
        }
        return Placement(title: title, picture: pic, pictureURL: (f < 0.5 ? a : b).placement.pictureURL, more: more, soft: (f < 0.5 ? a : b).placement.soft)
    }

    /// The placement in the reader, whose layout past 1000 points is not the site's.
    public func readerPlacement(for page: URL, width: Double) -> Placement? {
        oneColumn(for: page, width: width) ?? placement(for: page, width: width)
    }

    /// The reader keeps an essay's sheet in one centred column at every width (reader.js, oneColumn), so past the widest
    /// sample of that layout the sheet only moves to the middle. A mix with the site's two-column samples put the title
    /// over the picture ("How Attention Works in a Transformer" at 960 points: only its second line could be read).
    /// Nil for a page whose title is not on such a sheet (the Canon, About).
    private func oneColumn(for page: URL, width: Double) -> Placement? {
        guard width.isFinite, let s = pages[SiteURL.key(page)]?.samples else { return nil }
        let narrow = s.filter { $0.fw <= 1000 }.suffix(2)
        guard narrow.count == 2, let a = narrow.first, let b = narrow.last, width > b.fw + 0.5,
              let p = a.placement.title.first, let q = b.placement.title.first,
              abs(p.box.w - q.box.w) < 0.6, abs((q.box.x - p.box.x) - (b.fw - a.fw) / 2) < 0.6 else { return nil }
        let shift = (width - b.fw) / 2
        // A title sized by the window's width still grows, up to its size on the widest page.
        var grow = 1.0
        if q.fontSize - p.fontSize > 0.2, let top = s.last?.placement.title.first?.fontSize, top > q.fontSize {
            grow = min(width / b.fw, top / q.fontSize)
        }
        var out = b.placement
        out.title = out.title.map { t in
            var t = t
            t.box.x += shift
            t.box.h *= grow; t.fontSize *= grow; t.lineHeight *= grow; t.letterSpacing *= grow
            return t
        }
        out.picture?.x += shift
        for k in out.more.indices { out.more[k].box.x += shift }
        return out
    }

    /// The page's name in one line.
    public func title(for page: URL) -> String? { coverTitle(for: page)?.replacingOccurrences(of: "\n", with: " ") }

    /// The title as the page sets it: a line break where a part of it stands in a block of its own.
    public func coverTitle(for page: URL) -> String? { pages[SiteURL.key(page)]?.title ?? nil }
}
