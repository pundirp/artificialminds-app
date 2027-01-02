import Foundation

/// What Home draws that `app.json` does not carry yet: Home's own pictures (the website's `img/home/`), their tint,
/// how each band's slice crops its picture (the website's `FRAMES`), the closed titles and the title lines. Read from
/// `Starter/home-art.json` (made by `tools/home-art.py`). When the index brings these fields the index wins; until
/// then Home looks as the website's home does. Every field is optional on read: a card or picture that is missing
/// falls back to the index's own card picture, cropped at its centre.
public struct HomeArt: Sendable, Equatable {
    public struct Line: Sendable, Equatable, Hashable {
        public var text: String
        public var keepTogether: Bool
    }
    public struct Pic: Sendable, Equatable, Hashable {
        public var url: URL
        public var width: Double
        public var height: Double
        public var alt: String
        public var tint: String?
    }
    /// The website's slice framing for one picture (its `FRAMES` entry): boxes as fractions of the picture,
    /// `[left, top, right, bottom]`.
    public struct Frame: Sendable, Equatable, Hashable {
        public var ink: [Double]?
        public var bs: [Double]?
        public var ss: [Double]?
        public var bclip: [Double]?
        public var bink: [Double]?
    }
    public enum Kind: String, Sendable { case one, mosaic, pair, layers }
    public struct Card: Sendable, Equatable {
        public var number: Int
        public var address: URL
        public var closed: [String]
        public var lines: [Line]
        public var when: String?
        public var kind: Kind
        /// Width over height of the open drawing.
        public var far: Double
        public var alt: String
        public var pics: [Pic]
        /// One frame (one, pair, layers) or one per picture (mosaic).
        public var frame: Frame?
        public var frames: [Frame]
    }

    public var bandMin = 62.0, bandVW = 17.4, bandMax = 92.0
    public var pr = 1.95, pr1 = 3.68
    public var cards: [Card] = []

    public init() {}

    /// The card for a piece's address, if the file has one.
    public func card(for url: URL) -> Card? {
        let k = SiteURL.key(url)
        return cards.first { SiteURL.key($0.address) == k }
    }

    /// The title in its lines, for a piece whose title the website breaks (cards 6 and 10).
    public func lines(for url: URL) -> [Line]? {
        guard let c = card(for: url), c.lines.count > 1 else { return nil }
        return c.lines
    }

    public static func decode(_ data: Data) throws -> HomeArt {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw IndexError.notJSON }
        var a = HomeArt()
        if let b = root["band"] as? [String: Any] {
            a.bandMin = num(b["min"]) ?? a.bandMin; a.bandVW = num(b["vw"]) ?? a.bandVW; a.bandMax = num(b["max"]) ?? a.bandMax
        }
        a.pr = num(root["pr"]) ?? a.pr
        a.pr1 = num(root["pr1"]) ?? a.pr1
        for case let c as [String: Any] in root["cards"] as? [Any] ?? [] {
            guard let n = c["n"] as? Int, let s = c["address"] as? String, let address = URL(string: s) else { continue }
            let pics: [Pic] = (c["pics"] as? [Any] ?? []).compactMap { x in
                guard let p = x as? [String: Any], let us = p["url"] as? String, let u = URL(string: us),
                      let w = num(p["w"]), let h = num(p["h"]), w > 0, h > 0 else { return nil }
                return Pic(url: u, width: w, height: h, alt: p["alt"] as? String ?? "", tint: p["tint"] as? String)
            }
            let lines: [Line] = (c["lines"] as? [Any] ?? []).compactMap { x in
                guard let l = x as? [String: Any], let t = l["t"] as? String else { return nil }
                return Line(text: t, keepTogether: l["nowrap"] as? Bool ?? false)
            }
            a.cards.append(Card(number: n, address: address, closed: c["closed"] as? [String] ?? [],
                                lines: lines, when: c["when"] as? String,
                                kind: Kind(rawValue: c["kind"] as? String ?? "") ?? .one,
                                far: num(c["far"]) ?? 1.5, alt: c["alt"] as? String ?? "", pics: pics,
                                frame: (c["frame"] as? [String: Any]).map(frame),
                                frames: (c["frames"] as? [Any] ?? []).compactMap { ($0 as? [String: Any]).map(frame) }))
        }
        return a
    }

    static func num(_ v: Any?) -> Double? {
        if let d = v as? Double { return d }
        if let i = v as? Int { return Double(i) }
        if let n = v as? NSNumber { return n.doubleValue }
        return nil
    }
    static func box(_ v: Any?) -> [Double]? {
        guard let a = v as? [Any] else { return nil }
        let d = a.compactMap(num)
        return d.count == 4 ? d : nil
    }
    static func frame(_ f: [String: Any]) -> Frame {
        Frame(ink: box(f["ink"]), bs: box(f["bs"]), ss: box(f["ss"]), bclip: box(f["bclip"]), bink: box(f["bink"]))
    }

    /// The band height on phones: the website's `clamp(62px, 17.4vw, 92px)`.
    public func bandHeight(width: Double) -> Double { min(bandMax, max(bandMin, width * bandVW / 100)) }
}

/// Where a slice's picture sits in its window, as the website's `frameB` places it at rest: the picture drawn at
/// `scale` times its natural size, its top left corner at (`x`, `y`) from the window's top left.
public struct SlicePlacement: Sendable, Equatable {
    public var scale: Double
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
}

public enum SliceFrame {
    /// The website's `frameB(w, h, nw, nh, sub, ink, cover, fill)`, with the ink bounds recalculated at each endpoint.
    public static func band(w: Double, h: Double, nw: Double, nh: Double, sub: [Double]?, ink: [Double]?,
                            cover: Bool, fill: Bool, hover: Bool = false) -> SlicePlacement {
        let sub = sub ?? [0, 0, 1, 1], ink = ink ?? [0, 0, 1, 1]
        let sw = (sub[2] - sub[0]) * nw, sh = (sub[3] - sub[1]) * nh
        var sMin = cover ? max(w / nw, h / nh) : 0
        if fill { sMin = max(sMin, w / ((ink[2] - ink[0]) * nw), h / ((ink[3] - ink[1]) * nh)) }
        let rest = max(fill ? max(h / sh, w / sw) : min(h / sh, w / sw), sMin)
        let s = hover ? max(rest * 0.706, sMin) : rest
        let cx0 = (sub[0] + sub[2]) / 2, cy0 = (sub[1] + sub[3]) / 2
        // An empty window (0 wide or high, as during layout) gives scale 0: the window then holds the whole
        // picture, so centre it rather than divide by zero into NaN.
        let hx = s > 0 ? w / (2 * s * nw) : .infinity, hy = s > 0 ? h / (2 * s * nh) : .infinity
        let cx = (2 * hx >= ink[2] - ink[0]) ? (ink[0] + ink[2]) / 2 : clamp(cx0, ink[0] + hx, ink[2] - hx)
        let cy = (2 * hy >= ink[3] - ink[1]) ? (ink[1] + ink[3]) / 2 : clamp(cy0, ink[1] + hy, ink[3] - hy)
        return SlicePlacement(scale: s, x: w / 2 - s * cx * nw, y: h / 2 - s * cy * nh, width: nw * s, height: nh * s)
    }

    /// A band's single picture (kinds one, pair, layers), as the website's `bandFrame`.
    public static func single(_ card: HomeArt.Card, w: Double, h: Double, hover: Bool = false) -> SlicePlacement? {
        guard let p = card.pics.first else { return nil }
        let f = card.frame
        let ss = f?.ss
        return band(w: w, h: h, nw: p.width, nh: p.height, sub: ss ?? f?.bs, ink: f?.bink ?? f?.ink, cover: false, fill: ss != nil, hover: hover)
    }

    /// One cell of the gallery card's six.
    public static func cell(_ card: HomeArt.Card, index i: Int, w: Double, h: Double, hover: Bool = false) -> SlicePlacement? {
        guard i < card.pics.count else { return nil }
        let p = card.pics[i], f = i < card.frames.count ? card.frames[i] : nil
        let ss = f?.ss
        return band(w: w, h: h, nw: p.width, nh: p.height, sub: ss ?? f?.bs, ink: [0, 0, 1, 1], cover: true, fill: ss != nil, hover: hover)
    }

    static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double { min(hi, max(lo, x)) }
}
