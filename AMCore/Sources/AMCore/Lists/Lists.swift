import Foundation

/// Home follows article order. A saved selection always uses the piece ID.
public struct HomeCard: Sendable, Equatable, Identifiable {
    public var piece: Piece
    public var number: String
    public var id: String { piece.id }
    /// Card 1 opens the gallery tab; every other card opens the reader.
    public var opensGallery: Bool { piece.kind == .gallery }
    /// The plain card for a kind this build does not know: the share picture, cropped plainly.
    public var picture: ImageRef? { piece.listPicture }
}

public enum HomeList {
    public static func cards(_ index: ContentIndex) -> [HomeCard] {
        let shown = index.pieces.filter { $0.status.isShown }
        var cards: [HomeCard] = []
        for p in shown where p.kind != .experiment {
            // Legacy indexes grouped articles by project. Only actual child pieces stay nested.
            if case .piece? = PartOf.resolve(p, in: index) { continue }
            cards.append(HomeCard(piece: p, number: String(cards.count + 1)))
        }
        return cards
    }
}

/// Latest: every piece by full date, under month headings, "New" since the last visit, undated last.
public struct LatestSection: Sendable, Equatable {
    public struct Row: Sendable, Equatable, Identifiable {
        public var piece: Piece
        public var isNew: Bool
        public var isUpdated: Bool
        public var id: String { piece.id }
    }
    /// "December 2026", or nil for the undated section.
    public var heading: String?
    public var rows: [Row]
}

public enum LatestList {
    static let months = ["January", "February", "March", "April", "May", "June", "July", "August",
                         "September", "October", "November", "December"]

    /// - Parameter lastVisit: the day Latest was last seen; pieces dated after it are New. With none (a first
    ///   visit), the newest piece is New.
    public static func sections(_ index: ContentIndex, lastVisit: PieceDate?) -> [LatestSection] {
        let shown = index.pieces.filter { $0.status.isShown && $0.kind != .experiment }
        let dated = shown.filter { $0.date != nil }.enumerated().sorted { a, b in
            a.element.date! != b.element.date! ? a.element.date! > b.element.date! : a.offset < b.offset
        }.map(\.element)
        var sections: [LatestSection] = []
        for (i, p) in dated.enumerated() {
            let d = p.date!
            let heading = "\(months[d.month - 1]) \(d.year)"
            // On a first visit the newest piece alone is New (the mock's isNew: `if (!S.lastVisit) return p === top`).
            let isNew = lastVisit.map { d > $0 } ?? (i == 0)
            let isUpdated = !isNew && (lastVisit.flatMap { lv in p.modified.map { $0 > lv } } ?? false)
            let row = LatestSection.Row(piece: p, isNew: isNew, isUpdated: isUpdated)
            if sections.last?.heading == heading { sections[sections.count - 1].rows.append(row) }
            else { sections.append(LatestSection(heading: heading, rows: [row])) }
        }
        let undated = shown.filter { $0.date == nil }
        if !undated.isEmpty {
            // Never marked New, never one of the three newest (mock round 9, item 10).
            sections.append(LatestSection(heading: nil, rows: undated.map { .init(piece: $0, isNew: false, isUpdated: false) }))
        }
        return sections
    }
}

/// Experiments: each essay's experiments, in the essay's order, numbered within it.
public struct ExperimentGroup: Sendable, Equatable {
    public var essay: Piece?
    public var experiments: [Piece]
}

public enum ExperimentList {
    public static func groups(_ index: ContentIndex) -> [ExperimentGroup] {
        let shown = index.pieces.filter { $0.status.isShown }
        let exps = shown.filter { $0.kind == .experiment }
        var groups: [ExperimentGroup] = []
        var used = Set<String>()
        for essay in shown where !essay.experiments.isEmpty {
            // An essay that names one experiment twice lists it once (SwiftUI needs each id once).
            var named = Set<String>()
            let list = essay.experiments.filter { named.insert($0).inserted }.compactMap { slug in exps.first { $0.id == slug } }
            list.forEach { used.insert($0.id) }
            if !list.isEmpty { groups.append(ExperimentGroup(essay: essay, experiments: list)) }
        }
        let rest = exps.filter { !used.contains($0.id) }
        for e in rest {
            let parent = PartOf.parentPiece(of: e, in: index)
            if let i = groups.firstIndex(where: { $0.essay?.id == parent?.id }) { groups[i].experiments.append(e) }
            else if parent == nil, let i = groups.firstIndex(where: { $0.essay == nil }) { groups[i].experiments.append(e) }
            else { groups.append(ExperimentGroup(essay: parent, experiments: [e])) }
        }
        return groups
    }
}

/// The gallery grid: rows that read across in the curator's order, each row the next n pictures at
/// one height filling the width, never cropped (mock `layoutGrid`).
public enum GalleryGrid {
    public struct Row: Sendable, Equatable {
        public var pictureIDs: [String]
        public var height: Double
    }

    public static func rows(_ pictures: [Picture], width: Double, gap: Double = 2) -> [Row] {
        let n = Layout.galleryColumns(width: width)
        var rows: [Row] = []
        var i = 0
        while i < pictures.count {
            let slice = Array(pictures[i..<min(i + n, pictures.count)])
            let aspects = slice.reduce(0) { $0 + usableAspect($1) }
            // A width narrower than the gaps leaves no room, never less than none.
            let room = max(0, width - gap * Double(slice.count - 1))
            var h = aspects > 0 ? room / aspects : 0
            if !h.isFinite { h = 0 }
            // A short last row keeps the height a full row would have, so it is not blown up.
            if slice.count < n, let prev = rows.last { h = min(h, prev.height) }
            rows.append(Row(pictureIDs: slice.map(\.id), height: h))
            i += n
        }
        // A last row of one picture would stand alone at the left with paper beside it (blind A08: picture 99 on the
        // iPhone): it joins the row before, which then fills the width at its own height, as every row does.
        if rows.count > 1, rows[rows.count - 1].pictureIDs.count == 1, n > 1 {
            let last = rows.removeLast(), prev = rows.removeLast()
            let ids = prev.pictureIDs + last.pictureIDs
            let byID = Dictionary(pictures.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            let aspects = ids.compactMap { byID[$0] }.reduce(0) { $0 + usableAspect($1) }
            // As in every row: a width narrower than the gaps leaves no room, never less than none.
            let room = max(0, width - gap * Double(ids.count - 1))
            var h = aspects > 0 ? room / aspects : prev.height
            if !h.isFinite || h < 0 { h = prev.height.isFinite ? max(0, prev.height) : 0 }
            rows.append(Row(pictureIDs: ids, height: h))
        }
        return rows
    }

    /// The picture that stands for a place in the grid, `y` points under the first row's top: the first one of the first row that is
    /// at least half in sight. A phone on its side has room for one row, and a strip of the row above took it.
    public static func place(at y: Double, in rows: [Row], gap: Double) -> String? {
        var top = 0.0
        for row in rows {
            if top + row.height + gap > y + 30 { return row.pictureIDs.first }
            top += row.height + gap
        }
        return nil
    }

    /// A damaged size (zero, negative or not finite) counts as a square, the default `Picture.aspect` gives a
    /// missing height.
    static func usableAspect(_ p: Picture) -> Double {
        let a = p.aspect
        return a.isFinite && a > 0 ? a : 1
    }
}
