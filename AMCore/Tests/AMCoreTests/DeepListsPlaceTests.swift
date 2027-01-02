import Foundation
import XCTest
@testable import AMCore
import struct AMCore.Picture

// Deep tests for the lists (Home, Latest, Experiments), the gallery grid, Spotlight and reading places.
// Helpers (DHLRandom, dhlPiece, dhlPicture, dhlCivil) live in DeepHomeListsTests.swift.

let dhlMonths = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

// MARK: - Home, Latest and Experiments

final class DeepListsTests: XCTestCase {
    func randomDate(_ rng: inout DHLRandom) -> PieceDate? {
        switch rng.int(0...9) {
        case 0: return nil
        case 1: return PieceDate(year: rng.int(2024...2027), precision: .year)
        case 2: return PieceDate(year: rng.int(2024...2027), month: rng.int(1...12), precision: .month)
        default: return dhlCivil(rng.int(19723...20819))   // 2024-01-01 .. 2026-12-31
        }
    }

    func randomStatus(_ rng: inout DHLRandom) -> PieceStatus {
        rng.pick([.live, .live, .live, .live, .held, .withdrawn, .unknown("draft")])
    }

    /// Home's cards over generated indexes: one card for every shown piece that is not an experiment and not a part
    /// of another, in the index's order.
    func testHomeCardsOverGeneratedIndexes() {
        var rng = DHLRandom(41)
        var fails = 0
        func fail(_ s: String) { if fails == 0 { print("DEEP home cards: \(s)") }; fails += 1 }
        for round in 0..<600 {
            let n = rng.int(1...24)
            var pieces: [Piece] = []
            for i in 0..<n {
                let kind: PieceKind = rng.pick([.essay, .essay, .essay, .experiment, .gallery, .unknown("story")])
                let project: String? = rng.chance(0.2) ? nil : String(rng.int(1...6))
                var partOf: String?
                switch rng.int(0...5) {
                case 0: partOf = project
                case 1: partOf = i > 0 ? "x\(rng.int(0...(i - 1)))" : nil
                case 2: partOf = "nothing-\(i)"
                case 3: partOf = String(rng.int(1...6))
                default: partOf = nil
                }
                pieces.append(dhlPiece("x\(i)", kind: kind, status: randomStatus(&rng), project: project, partOf: partOf))
            }
            let index = ContentIndex(site: dhlSite, pieces: pieces)
            let cards = HomeList.cards(index)
            let shown = pieces.filter { $0.status.isShown }
            let want = shown.filter { p in
                guard p.kind != .experiment else { return false }
                switch PartOf.resolve(p, in: index) { case .piece?: return false; default: return true }
            }
            if cards.map(\.piece.id) != want.map(\.id) { fail("round \(round): cards \(cards.map(\.piece.id)), expected \(want.map(\.id))"); continue }
            if Set(cards.map(\.id)).count != cards.count { fail("round \(round): a card twice") }
            for (offset, c) in cards.enumerated() {
                if c.opensGallery != (c.piece.kind == .gallery) { fail("round \(round): card \(c.piece.id) opens the wrong tab") }
                if c.number.isEmpty { fail("round \(round): card \(c.piece.id) has no number") }
                if c.number != String(offset + 1) { fail("nonsequential Home number") }
            }
        }
        XCTAssertEqual(fails, 0)
    }

    /// Latest over generated indexes and last visits: every shown piece once, newest first with ties in the index's
    /// order, one section per month, the undated last and never New, New exactly the pieces after the last visit.
    func testLatestSectionsOverGeneratedIndexes() {
        var rng = DHLRandom(42)
        var fails = 0
        func fail(_ s: String) { if fails == 0 { print("DEEP latest: \(s)") }; fails += 1 }
        for round in 0..<1500 {
            let n = rng.int(1...30)
            var pieces: [Piece] = []
            for i in 0..<n {
                let date = randomDate(&rng)
                pieces.append(dhlPiece("p\(i)", kind: rng.pick([.essay, .essay, .experiment, .gallery, .unknown("x")]), status: randomStatus(&rng),
                                       date: date, modified: rng.chance(0.4) ? randomDate(&rng) : nil))
            }
            let dates = pieces.compactMap(\.date)
            var visits: [PieceDate?] = [nil, dhlCivil(rng.int(19000...21500)), PieceDate(year: 1990, month: 1, day: 1), PieceDate(year: 2099, month: 12, day: 31)]
            if let d = dates.first { visits.append(PieceDate(year: d.year, month: d.month, day: d.day)) }
            let index = ContentIndex(site: dhlSite, pieces: pieces)
            for lastVisit in visits {
                let s = LatestList.sections(index, lastVisit: lastVisit)
                let rows = s.flatMap(\.rows)
                let want = pieces.filter { $0.status.isShown && $0.kind != .experiment }
                if rows.map(\.piece.id).sorted() != want.map(\.id).sorted() { fail("round \(round): rows \(rows.map(\.piece.id)) for \(want.map(\.id))"); continue }
                let order = Dictionary(uniqueKeysWithValues: pieces.enumerated().map { ($1.id, $0) })
                let dated = rows.filter { $0.piece.date != nil }
                if rows.prefix(dated.count).contains(where: { $0.piece.date == nil }) { fail("round \(round): an undated piece before a dated one") }
                for (a, b) in zip(dated, dated.dropFirst()) {
                    let x = a.piece.date!, y = b.piece.date!
                    if x < y { fail("round \(round): \(x) before \(y)") }
                    if !(x < y) && !(y < x) && order[a.piece.id]! > order[b.piece.id]! { fail("round \(round): pieces of one date out of the index's order") }
                }
                var headings = Set<String>()
                for (k, sec) in s.enumerated() {
                    if sec.rows.isEmpty { fail("round \(round): an empty section") }
                    if let h = sec.heading {
                        if !headings.insert(h).inserted { fail("round \(round): heading \(h) twice") }
                        for r in sec.rows where "\(dhlMonths[r.piece.date!.month - 1]) \(r.piece.date!.year)" != h {
                            fail("round \(round): \(r.piece.date!) under \(h)")
                        }
                    } else {
                        if k != s.count - 1 { fail("round \(round): the undated section is not last") }
                        if sec.rows.contains(where: { $0.isNew || $0.isUpdated || $0.piece.date != nil }) { fail("round \(round): undated section holds a dated or New row") }
                    }
                }
                for (i, r) in dated.enumerated() {
                    let d = r.piece.date!
                    let wantNew = lastVisit.map { d > $0 } ?? (i == 0)
                    if r.isNew != wantNew { fail("round \(round): \(d) New \(r.isNew) with last visit \(String(describing: lastVisit))") }
                    let wantUpdated = !wantNew && (lastVisit.flatMap { lv in r.piece.modified.map { $0 > lv } } ?? false)
                    if r.isUpdated != wantUpdated { fail("round \(round): \(d) Updated \(r.isUpdated)") }
                    if r.isNew && r.isUpdated { fail("round \(round): New and Updated at once") }
                }
                if lastVisit == nil && rows.filter(\.isNew).count != (dated.isEmpty ? 0 : 1) { fail("round \(round): a first visit marks \(rows.filter(\.isNew).count) New") }
                if lastVisit == PieceDate(year: 2099, month: 12, day: 31) && rows.contains(where: \.isNew) { fail("round \(round): New after a visit in the future") }
            }
        }
        XCTAssertEqual(fails, 0)
    }

    /// The exact boundaries: a piece dated the day of the last visit is not New, the day after is; a change made the
    /// day of the visit is not Updated, the day after is; months and years in order across a year's end.
    func testLatestBoundaries() {
        let pieces = [
            dhlPiece("a", date: PieceDate("2026-12-01"), modified: PieceDate("2026-12-01")),
            dhlPiece("b", date: PieceDate("2026-11-30"), modified: PieceDate("2026-12-02")),
            dhlPiece("c", date: PieceDate("2026-12-02")),
            dhlPiece("d", date: PieceDate("2027-01-01")),
            dhlPiece("e", date: PieceDate("2026-12-31"), modified: PieceDate("2027-03-01")),
            dhlPiece("f", date: PieceDate("2024-02-29")),
            dhlPiece("g"),
        ]
        let index = ContentIndex(site: dhlSite, pieces: pieces)
        let s = LatestList.sections(index, lastVisit: PieceDate("2026-12-01"))
        XCTAssertEqual(s.map(\.heading), ["January 2027", "December 2026", "November 2026", "February 2024", nil])
        XCTAssertEqual(s[1].rows.map(\.piece.id), ["e", "c", "a"])
        let rows = Dictionary(uniqueKeysWithValues: s.flatMap(\.rows).map { ($0.piece.id, $0) })
        XCTAssertEqual(rows["a"]?.isNew, false, "dated the day of the visit")
        XCTAssertEqual(rows["a"]?.isUpdated, false, "changed the day of the visit")
        XCTAssertEqual(rows["b"]?.isUpdated, true, "changed the day after")
        XCTAssertEqual(rows["c"]?.isNew, true, "dated the day after")
        XCTAssertEqual(rows["e"]?.isNew, true)
        XCTAssertEqual(rows["e"]?.isUpdated, false, "New wins over Updated")
        XCTAssertEqual(rows["g"]?.isNew, false)
        XCTAssertEqual(LatestList.sections(index, lastVisit: PieceDate("2027-01-01")).flatMap(\.rows).filter(\.isNew).count, 0)
        XCTAssertEqual(LatestList.sections(index, lastVisit: nil).flatMap(\.rows).filter(\.isNew).map(\.piece.id), ["d"])
        XCTAssertEqual(LatestList.sections(ContentIndex(site: dhlSite, pieces: [dhlPiece("u")]), lastVisit: nil).map(\.heading), [nil])
        XCTAssertEqual(LatestList.sections(ContentIndex(site: dhlSite, pieces: [dhlPiece("h", status: .held, date: PieceDate("2026-01-01"))]), lastVisit: nil), [])
    }

    /// Experiments over generated indexes: every shown experiment exactly once, no hidden one, no empty group, one
    /// group per essay, and an essay's own list in its order.
    func testExperimentGroupsOverGeneratedIndexes() {
        var rng = DHLRandom(43)
        var fails = 0
        func fail(_ s: String) { if fails == 0 { print("DEEP experiments: \(s)") }; fails += 1 }
        for round in 0..<1500 {
            let ne = rng.int(1...5), nx = rng.int(0...14)
            var xs: [Piece] = []
            for j in 0..<nx {
                var partOf: String?
                switch rng.int(0...4) {
                case 0: partOf = "E\(rng.int(0...(ne - 1)))"
                case 1: partOf = "P\(rng.int(0...(ne - 1)))"
                case 2: partOf = "nonsense"
                default: partOf = nil
                }
                xs.append(dhlPiece("X\(j)", kind: .experiment, status: randomStatus(&rng), project: rng.chance(0.5) ? "P\(rng.int(0...(ne - 1)))" : nil, partOf: partOf))
            }
            // Each experiment is listed by at most one essay, once.
            var free = xs.map(\.id).reversed().map { $0 }
            var essays: [Piece] = []
            for e in 0..<ne {
                var list: [String] = []
                for _ in 0..<rng.int(0...4) where !free.isEmpty && rng.chance(0.7) {
                    free.dhlShuffle(&rng)
                    list.append(free.removeLast())
                }
                if rng.chance(0.2) { list.insert("ghost-\(e)", at: rng.int(0...list.count)) }
                essays.append(dhlPiece("E\(e)", status: randomStatus(&rng), project: "P\(e)", experiments: list))
            }
            var pieces = essays + xs
            pieces.dhlShuffle(&rng)
            let index = ContentIndex(site: dhlSite, pieces: pieces)
            let groups = ExperimentList.groups(index)
            let listed = groups.flatMap(\.experiments).map(\.id)
            let want = xs.filter { $0.status.isShown }.map(\.id)
            if listed.sorted() != want.sorted() { fail("round \(round): listed \(listed), shown \(want)"); continue }
            if groups.contains(where: { $0.experiments.isEmpty }) { fail("round \(round): an empty group") }
            let keys = groups.map { $0.essay?.id ?? "-" }
            if Set(keys).count != keys.count { fail("round \(round): an essay heads two groups: \(keys)") }
            for g in groups {
                guard let e = g.essay, essays.contains(where: { $0.id == e.id }) else { continue }
                let own = e.experiments.filter { slug in xs.contains { $0.id == slug && $0.status.isShown } }
                if Array(g.experiments.prefix(own.count).map(\.id)) != own { fail("round \(round): essay \(e.id)'s own list \(own) is not first, in order: \(g.experiments.map(\.id))") }
            }
        }
        XCTAssertEqual(fails, 0)
    }

    /// An essay whose list names one experiment twice (a slip in the file) still lists it once: the Experiments tab
    /// identifies rows by the experiment's id, and numbers them within the essay.
    func testAnExperimentNamedTwiceIsListedOnce() {
        let e = dhlPiece("E", experiments: ["X1", "X2", "X1"])
        let index = ContentIndex(site: dhlSite, pieces: [e, dhlPiece("X1", kind: .experiment, partOf: "E"), dhlPiece("X2", kind: .experiment, partOf: "E")])
        let ids = ExperimentList.groups(index).flatMap(\.experiments).map(\.id)
        if ids.count != Set(ids).count { print("DEEP essay listing [X1, X2, X1]: the Experiments tab shows \(ids)") }
        XCTAssertEqual(ids, ["X1", "X2"])
    }

    /// Layout choices never step back as the window widens; the gallery has an even number of columns below 1100.
    func testLayoutChoicesAreMonotonicInWidth() {
        var lastCols = 0, lastNav = -1, lastHome = -1, lastBand = 0.0
        func navRank(_ n: Layout.Navigation) -> Int { [Layout.Navigation.tabBar, .rail, .sidebar].firstIndex(of: n)! }
        func homeRank(_ width: Double) -> Int {
            HomeGeometry(width: width, height: 720, count: 12, largeText: false,
                         tucked: false, selected: false).columns ? 1 : 0
        }
        for i in -100...40000 {
            let w = Double(i) * 0.1
            let cols = Layout.galleryColumns(width: w)
            XCTAssertGreaterThanOrEqual(cols, lastCols, "at \(w)")
            if w < 1100 { XCTAssertEqual(cols % 2, 0, "an even number of columns at \(w)") }
            XCTAssertGreaterThanOrEqual(navRank(Layout.navigation(width: w)), lastNav, "at \(w)")
            XCTAssertGreaterThanOrEqual(homeRank(w), lastHome, "at \(w)")
            XCTAssertGreaterThanOrEqual(Layout.bandHeight(width: w), lastBand, "at \(w)")
            lastCols = cols; lastNav = navRank(Layout.navigation(width: w)); lastHome = homeRank(w); lastBand = Layout.bandHeight(width: w)
        }
        XCTAssertEqual([599.999, 600, 1099.999, 1100].map { Layout.galleryColumns(width: $0) }, [2, 4, 4, 5])
        XCTAssertEqual([999.999, 1000, 1499.999, 1500].map { Layout.navigation(width: $0) }, [.tabBar, .rail, .rail, .sidebar])
        XCTAssertEqual([599.999, 600, 886.999, 887, 999.999, 1000].map(homeRank), [0, 0, 0, 1, 1, 1])
        for w in [Double.nan, .infinity, -.infinity] {
            XCTAssertTrue([2, 4, 5].contains(Layout.galleryColumns(width: w)))
            XCTAssertTrue((62...92).contains(Layout.bandHeight(width: w)))
        }
    }
}

extension Array {
    /// Fisher-Yates driven by the seeded generator.
    mutating func dhlShuffle(_ rng: inout DHLRandom) {
        guard count > 1 else { return }
        for i in stride(from: count - 1, to: 0, by: -1) { swapAt(i, rng.int(0...i)) }
    }
}

// MARK: - The gallery grid

final class DeepGalleryGridTests: XCTestCase {
    /// Thousands of generated picture sets at generated widths and gaps: every picture once and in order, heights
    /// finite and never negative, full rows fill the width, a short last row is no taller than the row before, and
    /// no picture stands alone in the last row.
    func testRowsOverThousandsOfGeneratedSets() {
        var rng = DHLRandom(51)
        var fails = 0
        func fail(_ s: String) { if fails < 3 { print("DEEP gallery grid: \(s)") }; fails += 1 }
        let breakpoints: [Double] = [599.999, 600, 1099.999, 1100, 0, 1, 2, 3, 320, 375, 390, 402, 744, 820, 1024, 1366, 2732]
        for round in 0..<4000 {
            let count = rng.chance(0.1) ? rng.int(0...3) : rng.int(0...60)
            let pics = (0..<count).map { i -> Picture in
                if rng.chance(0.04) { return dhlPicture("g\(i)", rng.pick([0, -800, 1, 100_000]), rng.pick([0, -600, 1, 100_000])) }
                return dhlPicture("g\(i)", rng.int(1...6000), rng.int(1...6000))
            }
            let width = rng.chance(0.4) ? rng.pick(breakpoints) : rng.double(0, 3000)
            let gap = rng.pick([0.0, 1, 2, 10, 24])
            let rows = GalleryGrid.rows(pics, width: width, gap: gap)
            let n = Layout.galleryColumns(width: width)
            let aspect = Dictionary(uniqueKeysWithValues: pics.map { ($0.id, $0.aspect.isFinite && $0.aspect > 0 ? $0.aspect : 1) })
            let tag = "round \(round): \(count) pictures at width \(width), gap \(gap)"
            if rows.flatMap(\.pictureIDs) != pics.map(\.id) { fail("\(tag): pictures lost, repeated or reordered"); continue }
            for (k, r) in rows.enumerated() {
                if r.pictureIDs.isEmpty { fail("\(tag): an empty row"); break }
                if !(r.height.isFinite && r.height >= 0) { fail("\(tag): row \(k) height \(r.height)"); break }
                let isLast = k == rows.count - 1
                if r.pictureIDs.count > n + (isLast ? 1 : 0) { fail("\(tag): row \(k) holds \(r.pictureIDs.count) in \(n) columns"); break }
                let used = r.pictureIDs.map { aspect[$0]! * r.height }.reduce(0, +) + gap * Double(r.pictureIDs.count - 1)
                let room = width - gap * Double(r.pictureIDs.count - 1)
                let fullRow = r.pictureIDs.count >= n || rows.count == 1
                if room > 0 && fullRow && abs(used - width) > 1e-6 * max(1, width) { fail("\(tag): row \(k) of \(r.pictureIDs.count) is \(used) wide"); break }
                if room > 0 && !fullRow {
                    if used > width + 1e-6 * max(1, width) { fail("\(tag): the short last row is \(used) wide"); break }
                    if k > 0 && r.height > rows[k - 1].height * (1 + 1e-12) { fail("\(tag): the short last row is taller than the row before"); break }
                }
            }
            if n > 1 && pics.count > 1 && rows.last?.pictureIDs.count == 1 { fail("\(tag): a picture alone in the last row") }
            if count == 0 && !rows.isEmpty { fail("\(tag): rows for no pictures") }
        }
        XCTAssertEqual(fails, 0)
    }

    /// Widths that are not numbers or are not finite never give an unusable row.
    func testRowsAtNonFiniteWidths() {
        let pics = (0..<9).map { dhlPicture("w\($0)", 800 + $0 * 50, 600) }
        for w in [Double.nan, .infinity, -.infinity, -1, -1e9, .greatestFiniteMagnitude, .leastNonzeroMagnitude] {
            let rows = GalleryGrid.rows(pics, width: w)
            XCTAssertEqual(rows.flatMap(\.pictureIDs), pics.map(\.id), "\(w)")
            for r in rows { XCTAssertTrue(r.height.isFinite && r.height >= 0, "width \(w): \(r.height)") }
        }
    }

    /// The place that a turn and a new start bring back is the first row at least half in sight, and no strip of the row above it.
    /// Brought to the top of the screen, that row is the place again.
    func testThePlaceIsTheFirstRowHalfInSight() {
        let rows = [("a", 100.0), ("b", 200.0), ("c", 60.0)].map { GalleryGrid.Row(pictureIDs: [$0.0, $0.0 + "2"], height: $0.1) }
        for (y, place) in [(-30.0, "a"), (0, "a"), (49, "a"), (51, "b"), (69, "b"), (110, "b"), (209, "b"), (211, "c"), (320, "c"), (349, "c")] {
            XCTAssertEqual(GalleryGrid.place(at: y, in: rows, gap: 10), place, "\(y) points under the first row's top")
        }
        XCTAssertNil(GalleryGrid.place(at: 351, in: rows, gap: 10), "past the last row there is no place")
    }
}

// MARK: - Spotlight

final class DeepSpotlightTests: XCTestCase {
    func essayLike(_ p: Piece) -> Bool {
        if case .unknown = p.kind { return true }
        return p.kind == .essay
    }

    let hostileIDs = ["intro", "a b", "\u{E9}t\u{E9}", "\u{5E9}\u{5DC}\u{5D5}\u{5DD}", "\u{1F600}", "x#y", "50%", "a/b?c", "", "e\u{301}",
                      "tab\there", "\u{200B}zw", "%20", "ch-1", "CH-1", "\u{661}\u{662}", "line\r\nbreak"]

    /// Generated indexes: one entry per shown piece, per chapter of a shown essay, per live picture; identifiers
    /// unique; a chapter's address is its piece's page with the chapter's id as the fragment, so a tap lands there.
    func testEntriesAreCompleteAndUniqueOverGeneratedIndexes() {
        var rng = DHLRandom(61)
        var fails = 0
        func fail(_ s: String) { if fails < 3 { print("DEEP spotlight: \(s)") }; fails += 1 }
        for round in 0..<400 {
            var pieces: [Piece] = []
            for i in 0..<rng.int(1...12) {
                let kind: PieceKind = rng.pick([.essay, .essay, .experiment, .gallery, .unknown("story")])
                var ids = hostileIDs
                ids.dhlShuffle(&rng)
                let chapters = ids.prefix(rng.int(0...6)).enumerated().map { Chapter(num: String($0.offset + 1), title: "Chapter \($0.offset)", id: $0.element) }
                var p = dhlPiece("s\(i)", kind: kind, status: rng.pick([.live, .live, .held, .withdrawn]), chapters: chapters)
                if rng.chance(0.5) { p.card = ImageRef(url: URL(string: "https://artificial-minds.org/s\(i)/card.jpg")!, line: rng.pick(["One. Two.", "No stop", "Why? Because", ""])) }
                if rng.chance(0.3) { p.subtitle = "Sub \(i)." }
                pieces.append(p)
            }
            let pics = (0..<rng.int(0...20)).map { j in
                dhlPicture("q\(j)", 100, 100, retired: rng.chance(0.2) ? PieceDate(year: 2026) : nil, withURL: rng.chance(0.8))
            }
            let index = ContentIndex(site: dhlSite, pieces: pieces, pictures: pics)
            let e = SpotlightCatalog.entries(index)
            let shown = pieces.filter { $0.status.isShown }
            let chapters = shown.filter(essayLike).flatMap(\.chapters).count
            let live = pics.filter { $0.retired == nil }.count
            if e.count != shown.count + chapters + live { fail("round \(round): \(e.count) entries for \(shown.count) pieces, \(chapters) chapters, \(live) pictures") }
            if Set(e.map(\.id)).count != e.count {
                var seen = Set<String>()
                fail("round \(round): repeated identifier \(e.map(\.id).first { !seen.insert($0).inserted } ?? "")")
            }
            for p in pieces where !p.status.isShown {
                if e.contains(where: { SiteURL.key($0.url) == SiteURL.key(p.url) }) { fail("round \(round): hidden piece \(p.id) listed") }
            }
            for entry in e where entry.domain == .chapter {
                guard let piece = shown.first(where: { SiteURL.key($0.url) == SiteURL.key(entry.url) }) else { fail("round \(round): chapter \(entry.url) of no piece"); continue }
                let frag = URLComponents(url: entry.url, resolvingAgainstBaseURL: false)?.fragment
                if !piece.chapters.contains(where: { $0.id == frag }) {
                    fail("round \(round): chapter address \(entry.url.absoluteString) reads back as fragment \(String(describing: frag)), no chapter of \(piece.id)")
                }
                if entry.line != piece.title { fail("round \(round): chapter line \(entry.line)") }
            }
            for p in shown {
                guard let entry = e.first(where: { $0.id == SiteURL.key(p.url) }) else { fail("round \(round): piece \(p.id) missing"); continue }
                let want: SpotlightEntry.Domain = p.kind == .gallery ? .gallery : p.kind == .experiment ? .experiment : .essay
                if entry.domain != want { fail("round \(round): piece \(p.id) in \(entry.domain)") }
            }
            for pic in pics where pic.retired == nil {
                if !e.contains(where: { $0.domain == .picture && $0.url == (pic.url ?? pic.file) && $0.title == pic.title }) { fail("round \(round): picture \(pic.id) missing") }
            }
            // Deletions: what the old list had and the new one lacks, nothing else.
            let other = SpotlightCatalog.entries(ContentIndex(site: dhlSite, pieces: Array(pieces.prefix(pieces.count / 2)), pictures: Array(pics.prefix(pics.count / 2))))
            let gone = SpotlightCatalog.deletions(old: e, new: other)
            if gone != e.map(\.id).filter({ id in !other.contains { $0.id == id } }) { fail("round \(round): deletions") }
            if !SpotlightCatalog.deletions(old: e, new: e).isEmpty { fail("round \(round): deletions from an unchanged list") }
        }
        XCTAssertEqual(fails, 0)
    }

    /// The contract (app-json-v1, section 3): `retired` lists pictures taken out of the gallery, and the app drops them.
    func testPictureInTheRetiredListIsNotInSpotlight() throws {
        let pic = dhlFixtureIndex.pictures[0]
        let i = try IndexDecoder.decode(Fixture.appJSON { $0["retired"] = [["id": pic.id, "retired": "2026-12-01"]] })
        let e = SpotlightCatalog.entries(i)
        let listed = e.contains { $0.domain == .picture && $0.url == (pic.url ?? pic.file) }
        if listed { print("DEEP top-level retired [{id: \(pic.id)}]: Spotlight still lists picture \(pic.id)") }
        XCTAssertFalse(listed)
        XCTAssertEqual(SpotlightCatalog.deletions(old: SpotlightCatalog.entries(dhlFixtureIndex), new: e).count, 1, "its entry is deleted")
    }

    /// The gallery's line keeps only its first sentence.
    func testFirstSentence() {
        let cases: [(String, String)] = [
            ("Can an artificial mind make art? 99 pictures.", "Can an artificial mind make art?"),
            ("Quiet pictures. Ninety-nine of them.", "Quiet pictures."),
            ("Wow! Look.", "Wow!"),
            ("No stop at all", "No stop at all"),
            ("", ""),
            ("Version 3.5 is out. Next", "Version 3.5 is out."),
            ("Ends here.", "Ends here."),
            ("Line one.\nLine two", "Line one."),
            ("A tab.\tthen", "A tab."),
            ("\u{201C}Quoted.\u{201D} Then", "\u{201C}Quoted.\u{201D} Then"),
            ("\u{5E9}\u{5DC}\u{5D5}\u{5DD}. \u{5E2}\u{5D5}\u{5DC}\u{5DD}", "\u{5E9}\u{5DC}\u{5D5}\u{5DD}."),
            ("Emoji \u{1F600}. More", "Emoji \u{1F600}."),
            ("...", "..."),
            ("Wait... what", "Wait..."),
        ]
        for (s, want) in cases { XCTAssertEqual(SpotlightCatalog.firstSentence(s), want, s.debugDescription) }
    }
}

// MARK: - Reading places

final class DeepPlaceTests: XCTestCase {
    let strangeText = ["", " ", "A general AI model", "\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}", "\u{5E9}\u{5DC}\u{5D5}\u{5DD} RTL",
                       "e\u{301}cole", "line\r\nbreak", "\u{200B}\u{200C}\u{200D}", "quote \" back \\ slash", "\u{0}nul", String(repeating: "long ", count: 400)]

    func randomPlace(_ rng: inout DHLRandom, url: String) -> ReadingPlace {
        let path = (0..<rng.int(0...8)).map { _ in rng.chance(0.1) ? rng.pick([Int.max, Int.min, -1, 0]) : rng.int(0...40) }
        let numbers: [Double] = [.nan, .infinity, -.infinity, -0.0, 0, 1, -1e-300, 1 + 1e-15, 0.5, 2, -7]
        let fraction = rng.chance(0.3) ? rng.pick(numbers) : rng.double(-0.5, 1.5)
        let progress = rng.chance(0.3) ? rng.pick(numbers) : rng.double(-0.5, 1.5)
        return ReadingPlace(url: url, pageHash: rng.chance(0.3) ? nil : rng.pick(["h1", "h2", "", "\u{1F600}"]),
                            key: rng.pick(strangeText), path: path, quote: rng.pick(strangeText),
                            headingID: rng.chance(0.3) ? nil : rng.pick(strangeText), fraction: fraction, progress: progress,
                            inBack: rng.chance(0.2), savedAt: Date(timeIntervalSince1970: rng.double(-1e10, 1e10)))
    }

    /// Whatever numbers the page reports, a place holds a progress between 0 and 1 and a fraction of 1 at most, never
    /// without an end below.
    func testPlaceKeepsItsNumbersInBounds() {
        var rng = DHLRandom(71)
        for _ in 0..<20000 {
            let p = randomPlace(&rng, url: "https://artificial-minds.org/x.html")
            XCTAssertTrue(p.fraction >= -1000 && p.fraction <= 1 && !p.fraction.isNaN, "fraction \(p.fraction)")
            XCTAssertTrue(p.progress >= 0 && p.progress <= 1 && !p.progress.isNaN, "progress \(p.progress)")
        }
    }

    /// Places and place books survive being written and read back exactly, with strange text and extreme numbers.
    func testPlacesRoundTripThroughJSON() throws {
        var rng = DHLRandom(72)
        for round in 0..<300 {
            var book = PlaceBook()
            for _ in 0..<rng.int(0...12) {
                let u = "https://artificial-minds.org/\(rng.pick(["a", "b", "c", "\u{E9}t\u{E9}", "with space", "q?x=1"]))/\(rng.int(0...5)).html"
                book.save(randomPlace(&rng, url: u))
            }
            let data = try JSONEncoder().encode(book)
            let back = try JSONDecoder().decode(PlaceBook.self, from: data)
            if back != book { print("DEEP place book round \(round) does not read back the same") }
            XCTAssertEqual(back, book)
            for p in book.places.values {
                XCTAssertEqual(try JSONDecoder().decode(ReadingPlace.self, from: JSONEncoder().encode(p)), p)
            }
        }
    }

    /// Saving keeps the place the reader is reading: an appendix place never replaces one, a body place always does.
    func testSaveKeepsTheReadingPlace() {
        var rng = DHLRandom(73)
        for _ in 0..<500 {
            var book = PlaceBook()
            var model: [String: ReadingPlace] = [:]
            for _ in 0..<rng.int(1...40) {
                let p = randomPlace(&rng, url: "https://artificial-minds.org/\(rng.int(0...4)).html")
                book.save(p)
                if !p.inBack || model[p.url] == nil { model[p.url] = p }
            }
            XCTAssertEqual(book.places, model)
            for (k, p) in book.places { XCTAssertEqual(p.url, k) }
        }
    }

    func fixtureAddresses(_ index: ContentIndex) -> [String] {
        var out = index.pieces.map { SiteURL.key($0.url) }
        out += index.pieces.flatMap(\.was).map(SiteURL.key)
        out += index.moved.map { SiteURL.key($0.old) }
        out += (0..<5).map { "https://artificial-minds.org/nowhere-\($0).html" }
        return out
    }

    /// After a new index: only places of pieces still there and not withdrawn, each under its piece's current
    /// address, the newest of those that land together, nothing new; and a second pass changes nothing.
    func testReconcileProperties() throws {
        let base = dhlFixtureIndex
        let changed = try IndexDecoder.decode(Fixture.appJSON { top in
            Fixture.piece(&top, "3") { $0["status"] = "withdrawn" }
            Fixture.piece(&top, "9") { $0["status"] = "held" }
        })
        var rng = DHLRandom(74)
        for index in [base, changed] {
            let router = LinkRouter(index: index)
            let addresses = fixtureAddresses(index)
            for round in 0..<300 {
                var book = PlaceBook()
                var stamp = 0.0
                for _ in 0..<rng.int(0...25) {
                    stamp += rng.double(1, 1000)
                    var p = randomPlace(&rng, url: rng.pick(addresses))
                    p.savedAt = Date(timeIntervalSince1970: stamp)
                    book.save(p)
                }
                let before = book
                book.reconcile(router: router)
                XCTAssertLessThanOrEqual(book.places.count, before.places.count)
                for (k, p) in book.places {
                    XCTAssertEqual(p.url, k)
                    guard let piece = router.piece(forKey: k) else { XCTFail("round \(round): \(k) names no piece"); continue }
                    XCTAssertEqual(SiteURL.key(piece.url), k, "kept under the piece's current address")
                    XCTAssertNotEqual(piece.status, .withdrawn)
                }
                for old in before.places.values {
                    guard let piece = router.piece(forKey: old.url), piece.status != .withdrawn else { continue }
                    let kept = book.places[SiteURL.key(piece.url)]
                    XCTAssertNotNil(kept, "round \(round): the place in \(old.url) is lost")
                    XCTAssertGreaterThanOrEqual(kept?.savedAt ?? .distantPast, old.savedAt, "round \(round): the newest place wins")
                }
                var again = book
                again.reconcile(router: router)
                if again != book { print("DEEP reconcile is not stable on round \(round)") }
                XCTAssertEqual(again, book)
            }
        }
    }

    /// Continue reading is the newest unfinished place of a shown essay (or unknown kind), and "finished" starts at 0.97.
    func testContinueReadingPicksTheNewestUnfinishedEssay() {
        let index = dhlFixtureIndex
        let router = LinkRouter(index: index)
        let addresses = fixtureAddresses(index)
        var rng = DHLRandom(75)
        for _ in 0..<400 {
            var book = PlaceBook()
            var stamp = 0.0
            for _ in 0..<rng.int(0...15) {
                stamp += rng.double(1, 100)
                var p = randomPlace(&rng, url: rng.pick(addresses))
                p.savedAt = Date(timeIntervalSince1970: stamp)
                p.inBack = false
                book.save(p)
            }
            let want = book.places.values.sorted { $0.savedAt > $1.savedAt }.first { place in
                guard place.progress < 0.97, let p = router.piece(forKey: place.url), p.status.isShown else { return false }
                if case .unknown = p.kind { return true }
                return p.kind == .essay
            }
            let got = book.continueReading(router: router)
            XCTAssertEqual(got?.place, want)
            if let got { XCTAssertEqual(SiteURL.key(got.piece.url), router.piece(forKey: got.place.url).map { SiteURL.key($0.url) }) }
        }
        let essay = SiteURL.key(index.pieces.first { $0.id == "3" }!.url)
        for (progress, continued) in [(0.97, false), (0.9699999, true), (1.0, false), (0.0, true)] {
            var book = PlaceBook()
            book.save(ReadingPlace(url: essay, pageHash: nil, key: "k", path: [], quote: "", headingID: nil, fraction: 0, progress: progress, savedAt: Date()))
            XCTAssertEqual(book.continueReading(router: router) != nil, continued, "progress \(progress)")
        }
    }

    /// The restore ladder: the path only for the same page version, then key, quote, the part with an
    /// id of its own, heading, how far down the page, top, in that order.
    func testLadderShape() {
        var rng = DHLRandom(76)
        for _ in 0..<5000 {
            var p = randomPlace(&rng, url: "https://artificial-minds.org/x.html")
            if rng.chance(0.5) { p.anchorID = rng.pick(["st-tennessee", ""]); p.anchorFraction = rng.chance(0.2) ? nil : rng.pick([0, 0.4, 1]) }
            let current: String? = rng.chance(0.3) ? nil : rng.pick(["h1", "h2", "", "\u{1F600}"])
            let steps = RestoreStep.ladder(for: p, currentPageHash: current)
            var want: [RestoreStep] = []
            if let a = p.pageHash, a == current, !p.path.isEmpty { want.append(.path(p.path, fraction: p.fraction)) }
            want.append(.key(p.key, fraction: p.fraction))
            if !p.quote.isEmpty { want.append(.quote(p.quote, fraction: p.fraction)) }
            if let a = p.anchorID, !a.isEmpty { want.append(.anchor(a, fraction: p.anchorFraction ?? 0)) }
            if let h = p.headingID, !h.isEmpty { want.append(.heading(h)) }
            if p.progress > 0 { want.append(.progress(p.progress)) }
            want.append(.top)
            XCTAssertEqual(steps, want)
        }
        XCTAssertEqual(RestoreStep.reapplyAfterMilliseconds, RestoreStep.reapplyAfterMilliseconds.sorted())
    }

    /// The key folds case, accents, spaces, punctuation and invisible characters away, looks at 80 letters only, and is
    /// always eight lower-case hex digits; the quote is at most 40 characters with single spaces and none at the ends.
    func testPlaceKeyFoldsAsPromised() {
        var rng = DHLRandom(77)
        let letters = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        let noise = [" ", "  ", "\t", "\r\n", "\n", ",", ".", "!", "\u{2014}", "\u{200B}", "\u{200D}", "\u{FEFF}", "\u{301}", "'", "\u{A0}"]
        for _ in 0..<3000 {
            let base = String((0..<rng.int(0...120)).map { _ in rng.pick(letters) })
            let k = PlaceKey.key(base)
            XCTAssertEqual(k.count, 8)
            XCTAssertTrue(k.allSatisfy { "0123456789abcdef".contains($0) }, k)
            XCTAssertEqual(PlaceKey.key(base.uppercased()), k)
            XCTAssertEqual(PlaceKey.key(base.lowercased()), k)
            var noisy = ""
            for ch in base { noisy.append(ch); if rng.chance(0.3) { noisy += rng.pick(noise) } }
            XCTAssertEqual(PlaceKey.key(noisy), k, "noise changes nothing: \(noisy.debugDescription)")
            XCTAssertEqual(PlaceKey.normalise(base).count, min(80, base.count))
            if base.count >= 80 { XCTAssertEqual(PlaceKey.key(base + "tail"), k, "only 80 letters count") }
            let q = PlaceKey.quote(noisy)
            XCTAssertLessThanOrEqual(q.count, 40)
            XCTAssertFalse(q.hasPrefix(" ") || q.contains("  "), q.debugDescription)
        }
        let composed = "Caf\u{E9} na\u{EF}ve \u{C5}ngstr\u{F6}m", decomposed = composed.decomposedStringWithCanonicalMapping
        XCTAssertEqual(PlaceKey.key(composed), PlaceKey.key(decomposed))
        XCTAssertEqual(PlaceKey.key(composed), PlaceKey.key("cafe naive angstrom"))
    }

    /// The Swift key, normalised text and quote equal reader.js's (`Contract/reader.js`, which computes the key the app
    /// stores) on hostile text: scripts with marks, RTL, emoji, zero-width characters, CRLF, ligatures, numbers of every
    /// kind and seeded random mixes. Vectors made by running reader.js's own functions in node.
    static let readerVectors: [(text: String, normalised: String, key: String, quote: String?)] = [
        ("", "", "811c9dc5", ""),
        (" ", "", "811c9dc5", ""),
        ("\u{d}\u{a}", "", "811c9dc5", ""),
        ("\u{9}\u{9}Tabbed\u{d}\u{a}CRLF line\u{d}\u{a}", "tabbedcrlfline", "39b1eb5a", "Tabbed CRLF line"),
        ("e\u{301}cole", "ecole", "c8234bbd", "e\u{301}cole"),
        ("\u{e9}cole", "ecole", "c8234bbd", "\u{e9}cole"),
        ("\u{c9}COLE \u{c9}cole", "ecoleecole", "3068c405", "\u{c9}COLE \u{c9}cole"),
        ("\u{939}\u{93f}\u{928}\u{94d}\u{926}\u{940} \u{92a}\u{93e}\u{920} \u{92e}\u{947}\u{902} \u{92e}\u{93e}\u{924}\u{94d}\u{930}\u{93e}\u{90f}\u{901} \u{914}\u{930} \u{938}\u{902}\u{92f}\u{941}\u{915}\u{94d}\u{924}\u{93e}\u{915}\u{94d}\u{937}\u{930}", "\u{939}\u{93f}\u{928}\u{926}\u{940}\u{92a}\u{93e}\u{920}\u{92e}\u{92e}\u{93e}\u{924}\u{930}\u{93e}\u{90f}\u{914}\u{930}\u{938}\u{92f}\u{915}\u{924}\u{93e}\u{915}\u{937}\u{930}", "db3adb47", "\u{939}\u{93f}\u{928}\u{94d}\u{926}\u{940} \u{92a}\u{93e}\u{920} \u{92e}\u{947}\u{902} \u{92e}\u{93e}\u{924}\u{94d}\u{930}\u{93e}\u{90f}\u{901} \u{914}\u{930} \u{938}\u{902}\u{92f}\u{941}\u{915}\u{94d}\u{924}\u{93e}\u{915}\u{94d}\u{937}\u{930}"),
        ("\u{627}\u{64e}\u{644}\u{652}\u{639}\u{64e}\u{631}\u{64e}\u{628}\u{650}\u{64a}\u{64e}\u{651}\u{629}\u{64f} \u{644}\u{63a}\u{629} \u{62c}\u{645}\u{64a}\u{644}\u{629} \u{661}\u{662}\u{663}", "\u{627}\u{644}\u{639}\u{631}\u{628}\u{64a}\u{629}\u{644}\u{63a}\u{629}\u{62c}\u{645}\u{64a}\u{644}\u{629}\u{661}\u{662}\u{663}", "0a274203", "\u{627}\u{64e}\u{644}\u{652}\u{639}\u{64e}\u{631}\u{64e}\u{628}\u{650}\u{64a}\u{64e}\u{651}\u{629}\u{64f} \u{644}\u{63a}\u{629} \u{62c}\u{645}\u{64a}\u{644}\u{629} \u{661}\u{662}\u{663}"),
        ("\u{5e9}\u{5b8}\u{5c1}\u{5dc}\u{5d5}\u{5b9}\u{5dd} \u{5e2}\u{5d5}\u{5b9}\u{5dc}\u{5b8}\u{5dd}", "\u{5e9}\u{5dc}\u{5d5}\u{5dd}\u{5e2}\u{5d5}\u{5dc}\u{5dd}", "e30953b0", "\u{5e9}\u{5b8}\u{5c1}\u{5dc}\u{5d5}\u{5b9}\u{5dd} \u{5e2}\u{5d5}\u{5b9}\u{5dc}\u{5b8}\u{5dd}"),
        ("\u{200f}\u{645}\u{631}\u{62d}\u{628}\u{627}\u{200e} abc \u{202b}embedded\u{202c}", "\u{645}\u{631}\u{62d}\u{628}\u{627}abcembedded", "b8ca12f0", "\u{200f}\u{645}\u{631}\u{62d}\u{628}\u{627}\u{200e} abc \u{202b}embedded\u{202c}"),
        ("Hello \u{1f44b}\u{1f3fd} world \u{1f468}\u{200d}\u{1f469}\u{200d}\u{1f467}\u{200d}\u{1f466} \u{1f1ee}\u{1f1f3} 1\u{fe0f}\u{20e3} #\u{fe0f}\u{20e3}", "helloworld1", "2bde51f0", "Hello \u{1f44b}\u{1f3fd} world \u{1f468}\u{200d}\u{1f469}\u{200d}\u{1f467}\u{200d}\u{1f466} \u{1f1ee}\u{1f1f3} 1\u{fe0f}\u{20e3} #\u{fe0f}"),
        ("zero\u{200b}width\u{200c}non\u{200d}join\u{2060}word", "zerowidthnonjoinword", "23dad684", "zero\u{200b}width\u{200c}non\u{200d}join\u{2060}word"),
        ("\u{130}I\u{131}i \u{130}stanbul", "ii\u{131}iistanbul", "08d94d59", "\u{130}I\u{131}i \u{130}stanbul"),
        ("Stra\u{df}e \u{1e9e} STRASSE", "stra\u{df}e\u{df}strasse", "8adb7ef5", "Stra\u{df}e \u{1e9e} STRASSE"),
        ("\u{3a3}\u{38a}\u{3a3}\u{3a5}\u{3a6}\u{39f}\u{3a3} \u{3cc}\u{3c3}\u{3bf}\u{3c2} \u{390}", "\u{3c3}\u{3b9}\u{3c3}\u{3c5}\u{3c6}\u{3bf}\u{3c3}\u{3bf}\u{3c3}\u{3bf}\u{3c2}\u{3b9}", "8bcb02d2", "\u{3a3}\u{38a}\u{3a3}\u{3a5}\u{3a6}\u{39f}\u{3a3} \u{3cc}\u{3c3}\u{3bf}\u{3c2} \u{390}"),
        ("\u{401}\u{436}\u{438}\u{43a} \u{432} \u{442}\u{443}\u{43c}\u{430}\u{43d}\u{435}", "\u{435}\u{436}\u{438}\u{43a}\u{432}\u{442}\u{443}\u{43c}\u{430}\u{43d}\u{435}", "68e1bea7", "\u{401}\u{436}\u{438}\u{43a} \u{432} \u{442}\u{443}\u{43c}\u{430}\u{43d}\u{435}"),
        ("\u{d55c}\u{ad6d}\u{c5b4} \u{d14d}\u{c2a4}\u{d2b8} \u{ac01}", "\u{1112}\u{1161}\u{11ab}\u{1100}\u{116e}\u{11a8}\u{110b}\u{1165}\u{1110}\u{1166}\u{11a8}\u{1109}\u{1173}\u{1110}\u{1173}\u{1100}\u{1161}\u{11a8}", "eab41462", "\u{d55c}\u{ad6d}\u{c5b4} \u{d14d}\u{c2a4}\u{d2b8} \u{ac01}"),
        ("\u{304c}\u{304e}\u{3050} \u{30d1}\u{30d4}\u{30d7} \u{6f22}\u{5b57}\u{304b}\u{306a}", "\u{304b}\u{304d}\u{304f}\u{30cf}\u{30d2}\u{30d5}\u{6f22}\u{5b57}\u{304b}\u{306a}", "be127bba", "\u{304c}\u{304e}\u{3050} \u{30d1}\u{30d4}\u{30d7} \u{6f22}\u{5b57}\u{304b}\u{306a}"),
        ("\u{e20}\u{e32}\u{e29}\u{e32}\u{e44}\u{e17}\u{e22} \u{e19}\u{e49}\u{e33}", "\u{e20}\u{e32}\u{e29}\u{e32}\u{e44}\u{e17}\u{e22}\u{e19}\u{e33}", "439bbfcc", "\u{e20}\u{e32}\u{e29}\u{e32}\u{e44}\u{e17}\u{e22} \u{e19}\u{e49}\u{e33}"),
        ("Ti\u{1ebf}ng Vi\u{1ec7}t c\u{f3} d\u{1ea5}u", "tiengvietcodau", "54deaac2", "Ti\u{1ebf}ng Vi\u{1ec7}t c\u{f3} d\u{1ea5}u"),
        ("\u{bd} \u{b2} \u{2462} \u{216b} \u{217b} \u{ff10}\u{ff11}\u{ff12} \u{663} \u{6f4} \u{7c1} \u{1372}", "\u{bd}\u{b2}\u{2462}\u{217b}\u{217b}\u{ff10}\u{ff11}\u{ff12}\u{663}\u{6f4}\u{7c1}\u{1372}", "67b475b8", "\u{bd} \u{b2} \u{2462} \u{216b} \u{217b} \u{ff10}\u{ff11}\u{ff12} \u{663} \u{6f4} \u{7c1} \u{1372}"),
        ("\u{fb01} \u{fb02} \u{fb03} \u{152}uvre \u{e6}on", "\u{fb01}\u{fb02}\u{fb03}\u{153}uvre\u{e6}on", "3f99a7f2", "\u{fb01} \u{fb02} \u{fb03} \u{152}uvre \u{e6}on"),
        ("\u{1d400}\u{1d401}\u{1d402} \u{1d7cf}\u{1d7d0}\u{1d7d1} \u{1d504}\u{1d505}", "\u{1d400}\u{1d401}\u{1d402}\u{1d7cf}\u{1d7d0}\u{1d7d1}\u{1d504}\u{1d505}", "833625e2", "\u{1d400}\u{1d401}\u{1d402} \u{1d7cf}\u{1d7d0}\u{1d7d1} \u{1d504}\u{1d505}"),
        ("\u{10400}\u{10401} Deseret", "\u{10428}\u{10429}deseret", "6de51a8c", "\u{10400}\u{10401} Deseret"),
        ("\u{13e3}\u{13b3}\u{13a9} Cherokee", "\u{abb3}\u{ab83}\u{ab79}cherokee", "f4c11fb5", "\u{13e3}\u{13b3}\u{13a9} Cherokee"),
        ("a\u{20dd}b\u{20e3}c", "abc", "1a47e90b", "a\u{20dd}b\u{20e3}c"),
        ("x\u{332}y\u{336}z", "xyz", "c4a1e8e0", "x\u{332}y\u{336}z"),
        ("  lead  and   trail  ", "leadandtrail", "26978e34", "lead and trail"),
        ("\u{a0}nbsp\u{2003}em\u{3000}ideo\u{2028}ls\u{2029}ps", "nbspemideolsps", "c29de6e1", "nbsp em ideo ls ps"),
        ("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", "5143e6d5", "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"),
        ("Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 ", "ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab1ab", "cac2321a", "Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 Ab1 "),
        ("\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}", "", "811c9dc5", "\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}\u{1f600}"),
        ("e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}", "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee", "29406009", "e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}e\u{301}"),
        ("\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}", "\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}", "a778ca0d", "\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}\u{672c}\u{8a9e}\u{65e5}"),
        ("line one\u{a}line two\u{a}\u{a}line three", "lineonelinetwolinethree", "a057d22b", "line one line two line three"),
        ("tab\u{9}here\u{b}vt\u{c}ff", "tabherevtff", "d80f4aec", "tab here vt ff"),
        ("!!!???...,,,;;;", "", "811c9dc5", "!!!???...,,,;;;"),
        ("The 3.5 billion-year-old answer: 42!", "the35billionyearoldanswer42", "75e9d8cd", "The 3.5 billion-year-old answer: 42!"),
        ("\u{1c4}\u{1c5}\u{1c6} \u{1c8}", "\u{1c6}\u{1c6}\u{1c6}\u{1c9}", "4f9572c0", "\u{1c4}\u{1c5}\u{1c6} \u{1c8}"),
        ("\u{a7b5}\u{a7b4} \u{a7b4}", "\u{a7b5}\u{a7b5}\u{a7b5}", "aea15006", "\u{a7b5}\u{a7b4} \u{a7b4}"),
        ("\u{149} \u{1f0} \u{390}", "\u{149}j\u{3b9}", "7413e13a", "\u{149} \u{1f0} \u{390}"),
        ("\u{130}\u{307}", "i", "ec0c35c4", "\u{130}\u{307}"),
        ("\u{24b6}\u{24d1}\u{1f170}", "\u{24d0}\u{24d1}\u{1f170}", "3833b0ec", "\u{24b6}\u{24d1}\u{1f170}"),
        ("\u{1d4d7}\u{1d4ee}\u{1d4f5}\u{1d4f5}\u{1d4f8}", "\u{1d4d7}\u{1d4ee}\u{1d4f5}\u{1d4f5}\u{1d4f8}", "ce0b5c3e", "\u{1d4d7}\u{1d4ee}\u{1d4f5}\u{1d4f5}\u{1d4f8}"),
        ("\u{ac0b}\u{922}\u{31c}\u{33f}\u{143}\u{5c}\u{634}\u{3046}\u{91c}\u{63f}\u{c6}\u{5d2}\u{3070}\u{5b1}\u{668}", "\u{1100}\u{1161}\u{11b2}\u{922}n\u{634}\u{3046}\u{91c}\u{63f}\u{e6}\u{5d2}\u{306f}\u{668}", "f5735045", "\u{ac0b}\u{922}\u{31c}\u{33f}\u{143}\u{5c}\u{634}\u{3046}\u{91c}\u{63f}\u{c6}\u{5d2}\u{3070}\u{5b1}\u{668}"),
        ("wG\u{36b}\u{5b3}\u{308b}\u{300}\u{64d}\u{36a}\u{304}\u{105}\u{445},[\u{5e9}H\u{64d}\u{16c}G\u{652}\u{166}\u{668}\u{eb}\u{368}\u{91f}\u{392}\u{63e}\u{ac00}\u{631}\u{4e1c}\u{42f}\u{669}\u{12f}\u{3077}\u{634}\u{f7}\u{316}\u{eb}\u{3047}\u{e6}\u{35c}\u{5b1}\u{44a}\u{3c9}", "wg\u{308b}a\u{445}\u{5e9}hug\u{167}\u{668}e\u{91f}\u{3b2}\u{63e}\u{1100}\u{1161}\u{631}\u{4e1c}\u{44f}\u{669}i\u{3075}\u{634}e\u{3047}\u{e6}\u{44a}\u{3c9}", "4f9be87e", "wG\u{36b}\u{5b3}\u{308b}\u{300}\u{64d}\u{36a}\u{304}\u{105}\u{445},[\u{5e9}H\u{64d}\u{16c}G\u{652}\u{166}\u{668}\u{eb}\u{368}\u{91f}\u{392}\u{63e}\u{ac00}\u{631}\u{4e1c}\u{42f}\u{669}\u{12f}\u{3077}\u{634}\u{f7}\u{316}\u{eb}\u{3047}\u{e6}\u{35c}"),
        ("\u{4e15}\u{3aa}\u{142}\u{f6}\u{5e9}~\u{17b}\u{103}\u{326}G\u{df}7\u{63e}:\u{14f}\u{3071}\u{e5}\u{43f}\u{df}\u{397}k\u{937}\u{91c}\u{5e8}\u{339}\u{f3}\u{158}\u{3078}\u{4e15}\u{df}\u{13c}\u{137}\u{396}\u{943}\u{5e9}\u{3091}\u{ac01}$\u{644}\u{3096}\u{39c}=\u{137}\u{ac0d}\u{3072}\u{ac15}\u{3041}", "\u{4e15}\u{3b9}\u{142}o\u{5e9}zag\u{df}7\u{63e}o\u{306f}a\u{43f}\u{df}\u{3b7}k\u{937}\u{91c}\u{5e8}or\u{3078}\u{4e15}\u{df}lk\u{3b6}\u{5e9}\u{3091}\u{1100}\u{1161}\u{11a8}\u{644}\u{3096}\u{3bc}k\u{1100}\u{1161}\u{11b4}\u{3072}\u{1100}\u{1161}\u{11bc}\u{3041}", "87f0059a", "\u{4e15}\u{3aa}\u{142}\u{f6}\u{5e9}~\u{17b}\u{103}\u{326}G\u{df}7\u{63e}:\u{14f}\u{3071}\u{e5}\u{43f}\u{df}\u{397}k\u{937}\u{91c}\u{5e8}\u{339}\u{f3}\u{158}\u{3078}\u{4e15}\u{df}\u{13c}\u{137}\u{396}\u{943}\u{5e9}\u{3091}\u{ac01}$\u{644}\u{3096}"),
        ("\u{3ad}\u{413}\u{929}\u{43b}\u{150}\u{12d}\u{ac16}\u{3055}\u{cb}I\u{200f}\u{440}\u{115}\u{10e}\u{941}\u{3b8}\u{15b}\u{64e}\u{63f}\u{15f}\u{5b5}\u{638}\u{3c4}g\u{f3}\u{157}p\u{156}\u{36c}\u{630}\u{43d}\u{307a}\u{3c4}\u{2160}>\u{3086}\u{f9}\u{303}\u{3084}\u{31b}\u{3095}\u{ff10}\u{325}\u{177}\u{105}$\u{935}\u{35f}\u{661}{;\u{175}\u{5d9}\u{3083}\u{4e0d}\u{62a}\u{365}\u{30c}\u{e6}?\u{100}\u{34c}\u{5de}\u{3bc}\u{30c}\u{5bb}\u{64a}\u{640}~\u{312}\u{ac0f}\u{306a}i\u{64e}\u{90a}\u{5e8}\u{162}\u{629}\u{42f}\u{94b}\u{91a}\u{5e8}\u{107}\u{311}\u{4e19}\u{b2}\u{e7}\u{109}\u{c0}\u{90d}\u{308b}\u{920}\u{30f}\u{174}\u{410}L\u{365}\u{627}\u{3088}\u{ac0a}\u{166}\u{16b}", "\u{3b5}\u{433}\u{928}\u{43b}oi\u{1100}\u{1161}\u{11bd}\u{3055}ei\u{440}ed\u{3b8}s\u{63f}s\u{638}\u{3c4}gorpr\u{630}\u{43d}\u{3078}\u{3c4}\u{2170}\u{3086}u\u{3084}\u{3095}\u{ff10}ya\u{935}\u{661}w\u{5d9}\u{3083}\u{4e0d}\u{62a}\u{e6}a\u{5de}\u{3bc}\u{64a}\u{640}\u{1100}\u{1161}\u{11b6}\u{306a}i\u{90a}\u{5e8}t\u{629}\u{44f}\u{94b}\u{91a}\u{5e8}c\u{4e19}\u{b2}cca\u{90d}\u{308b}\u{920}w\u{430}l\u{627}\u{3088}\u{1100}\u{1161}", "5eb86ef0", "\u{3ad}\u{413}\u{929}\u{43b}\u{150}\u{12d}\u{ac16}\u{3055}\u{cb}I\u{200f}\u{440}\u{115}\u{10e}\u{941}\u{3b8}\u{15b}\u{64e}\u{63f}\u{15f}\u{5b5}\u{638}\u{3c4}g\u{f3}\u{157}p\u{156}\u{36c}\u{630}\u{43d}\u{307a}\u{3c4}\u{2160}>\u{3086}\u{f9}\u{303}\u{3084}\u{31b}"),
        ("\u{ac07}Z\u{30c}\u{2160}\u{c7}\u{345}\u{34f}\u{4e12}\u{158}\u{908}\u{3bd}\u{f8}\u{151}\u{315}\u{91a}\u{334}\u{94a}\u{3a4}\u{329}\u{200e}\u{ed}\u{92b}\u{c1}\u{368}=", "\u{1100}\u{1161}\u{11ae}z\u{2170}c\u{4e12}r\u{908}\u{3bd}\u{f8}o\u{91a}\u{94a}\u{3c4}i\u{92b}a", "2d1207d6", "\u{ac07}Z\u{30c}\u{2160}\u{c7}\u{345}\u{34f}\u{4e12}\u{158}\u{908}\u{3bd}\u{f8}\u{151}\u{315}\u{91a}\u{334}\u{94a}\u{3a4}\u{329}\u{200e}\u{ed}\u{92b}\u{c1}\u{368}="),
        ("\u{32f}\u{4e1c}\u{175}\u{ac08}\u{623}\u{305c}\u{43c}\u{ac0c}\u{5e6}\u{3066}\u{3045}q\u{415}\u{919}\u{ed}\u{109}\u{f4}\u{368}\u{32a}:w\u{306e}\u{5b6}\u{3075}\u{5e4}\u{308a}\u{3074}\u{104}\u{35c}\u{166}J\u{342}\u{5dd}\u{3a1}/\u{42d}\u{906}\u{f8}\u{14c}\u{3091}\u{ac0a}\u{ac10}\u{939}\u{164}\u{3a3}\u{417}\u{4e12}\u{30e}\u{3064}\u{3041}\u{94c}\u{5e7}\u{173}\u{934}\u{304c}/\u{3068}\u{910}\u{e5}\u{16e}\u{5da}\u{105}\u{436}\u{3a2}\u{ac17}\u{939}\u{307d}\u{ac20}\u{11c}\u{14a}\u{320}\u{642}\u{440}\u{939}\u{396})\u{d7}\u{41d}\u{35c}\u{305a}\u{35d}\u{3b9}\u{d2}\u{906}\u{17c}\u{428}\u{360}\u{669}\u{927}d\u{307e}\u{127}\u{35e}\u{3054}J\u{34e}\u{3077}\u{13d}", "\u{4e1c}w\u{1100}\u{1161}\u{11af}\u{627}\u{305b}\u{43c}\u{1100}\u{1161}\u{11b3}\u{5e6}\u{3066}\u{3045}q\u{435}\u{919}icow\u{306e}\u{3075}\u{5e4}\u{308a}\u{3072}a\u{167}j\u{5dd}\u{3c1}\u{44d}\u{906}\u{f8}o\u{3091}\u{1100}\u{1161}\u{11b1}\u{1100}\u{1161}\u{11b7}\u{939}t\u{3c3}\u{437}\u{4e12}\u{3064}\u{3041}\u{94c}\u{5e7}u\u{933}\u{304b}\u{3068}\u{910}au\u{5da}a\u{436}\u{1100}\u{1161}\u{11be}\u{939}\u{307b}\u{1100}\u{1162}\u{11ab}g\u{14b}\u{642}\u{440}\u{939}\u{3b6}\u{43d}\u{3059}\u{3b9}o\u{906}", "19601a38", "\u{32f}\u{4e1c}\u{175}\u{ac08}\u{623}\u{305c}\u{43c}\u{ac0c}\u{5e6}\u{3066}\u{3045}q\u{415}\u{919}\u{ed}\u{109}\u{f4}\u{368}\u{32a}:w\u{306e}\u{5b6}\u{3075}\u{5e4}\u{308a}\u{3074}\u{104}\u{35c}\u{166}J\u{342}\u{5dd}\u{3a1}/\u{42d}\u{906}\u{f8}\u{14c}\u{3091}"),
        ("\u{ac05}\u{ac12}\u{91d}\u{444}\u{315}\u{312}\u{17f}\u{e5}\u{2160}\u{624}c\u{5e1}\u{41d}\u{3070}\u{43f}\u{ac1d}\u{426}\u{366}\u{359}\u{3a9}:\u{916}\u{e8}\u{3bd}\u{668}\u{e3}\u{164}\u{15d}\u{13f}\u{938}\u{2460}\u{4e1e}\u{ac02}\u{623}\u{307a}\u{396}\u{652}\u{91c}i\u{3a8}\u{4e06}\u{946}\u{369}\u{5bb}\u{ac01}\u{308e}\u{11b}f\u{3bb}\u{3a4}\u{64a}\u{ac03}\u{145}A\u{395}\u{300}]", "\u{1100}\u{1161}\u{11ac}\u{1100}\u{1161}\u{11b9}\u{91d}\u{444}\u{17f}a\u{2170}\u{648}c\u{5e1}\u{43d}\u{306f}\u{43f}\u{1100}\u{1162}\u{11a8}\u{446}\u{3c9}\u{916}e\u{3bd}\u{668}ats\u{140}\u{938}\u{2460}\u{4e1e}\u{1100}\u{1161}\u{11a9}\u{627}\u{3078}\u{3b6}\u{91c}i\u{3c8}\u{4e06}\u{1100}\u{1161}\u{11a8}\u{308e}ef\u{3bb}\u{3c4}\u{64a}\u{1100}\u{1161}\u{11aa}na\u{3b5}", "e45e85ad", "\u{ac05}\u{ac12}\u{91d}\u{444}\u{315}\u{312}\u{17f}\u{e5}\u{2160}\u{624}c\u{5e1}\u{41d}\u{3070}\u{43f}\u{ac1d}\u{426}\u{366}\u{359}\u{3a9}:\u{916}\u{e8}\u{3bd}\u{668}\u{e3}\u{164}\u{15d}\u{13f}\u{938}\u{2460}\u{4e1e}\u{ac02}\u{623}\u{307a}\u{396}\u{652}\u{91c}i\u{3a8}"),
        ("\u{104}\u{429}\u{422}\u{34c}p\u{362}\u{912}\u{62e}\u{112}\u{342}\u{304f}m\u{626}@\u{936}\u{93e}\u{4e12}\u{104}\u{12c}nZ\u{3050}^\u{ac11}L\u{620}\u{110}\u{368}\u{36e}\u{942}u\u{307}\u{428}\u{4e1b}\u{1f3fd}\u{5e9}\u{63c}\u{5d7}\u{5ba}\u{33b}\u{663}\u{317}\u{3042}\u{337}\u{d4}\u{107}\u{431}\u{33a}\u{3ad}\u{15a}\u{3070}\u{3095}\u{10a}\u{337}\u{ac13}\u{3ad}5\u{ac1e}\u{5e5}\u{42c}\u{5bc}\u{94c}Z\u{119}\u{426}\u{128}\u{943}\u{34e}\u{669}\u{442}\u{3047}\u{948}\u{cd}\u{d3}p\u{3ac}\u{5ba}\u{e9}", "a\u{449}\u{442}p\u{912}\u{62e}e\u{304f}m\u{64a}\u{936}\u{93e}\u{4e12}ainz\u{304f}\u{1100}\u{1161}\u{11b8}l\u{620}\u{111}u\u{448}\u{4e1b}\u{5e9}\u{63c}\u{5d7}\u{663}\u{3042}oc\u{431}\u{3b5}s\u{306f}\u{3095}c\u{1100}\u{1161}\u{11ba}\u{3b5}5\u{1100}\u{1162}\u{11a9}\u{5e5}\u{44c}\u{94c}ze\u{446}i\u{669}\u{442}\u{3047}iop\u{3b1}e", "a2259105", "\u{104}\u{429}\u{422}\u{34c}p\u{362}\u{912}\u{62e}\u{112}\u{342}\u{304f}m\u{626}@\u{936}\u{93e}\u{4e12}\u{104}\u{12c}nZ\u{3050}^\u{ac11}L\u{620}\u{110}\u{368}\u{36e}\u{942}u\u{307}\u{428}\u{4e1b}\u{1f3fd}\u{5e9}\u{63c}\u{5d7}\u{5ba}"),
        ("\u{15b}\u{200d}s\u{4e0b}\u{353}\u{424}\u{4e0a}b\u{152}\u{3096}\u{ac20}\u{ac06}\u{668}\u{3047}\u{3054}\u{627}\u{306b}\u{31f}\u{910}\u{63e}\u{305}\u{946}\u{44b}\u{648}\u{64f}\u{39f}\u{d6}\u{31b}\u{306b}\u{436}=\u{41b}\u{5e0}\u{3071}\u{64d}v\u{634}\u{317}\u{33c}\u{44f}\u{308d}e\u{934}\u{e9}\u{91d}\u{928}\u{132}\u{5d2}\u{c1}\u{30d}\u{306e}\u{4e0c}\u{11f}\u{3048}\u{315}\u{ac16}\u{334}\u{5bb}\u{122}\u{928}~\u{30c}\u{305d}uTnL\u{e0}\u{cc}\u{42b}\u{11e}\u{f6}\u{4e08}\u{621}\u{30d}", "ss\u{4e0b}\u{444}\u{4e0a}b\u{153}\u{3096}\u{1100}\u{1162}\u{11ab}\u{1100}\u{1161}\u{11ad}\u{668}\u{3047}\u{3053}\u{627}\u{306b}\u{910}\u{63e}\u{44b}\u{648}\u{3bf}o\u{306b}\u{436}\u{43b}\u{5e0}\u{306f}v\u{634}\u{44f}\u{308d}e\u{933}e\u{91d}\u{928}\u{133}\u{5d2}a\u{306e}\u{4e0c}g\u{3048}\u{1100}\u{1161}\u{11bd}g\u{928}\u{305d}utnlai\u{44b}go\u{4e08}\u{621}", "820d6cc1", "\u{15b}\u{200d}s\u{4e0b}\u{353}\u{424}\u{4e0a}b\u{152}\u{3096}\u{ac20}\u{ac06}\u{668}\u{3047}\u{3054}\u{627}\u{306b}\u{31f}\u{910}\u{63e}\u{305}\u{946}\u{44b}\u{648}\u{64f}\u{39f}\u{d6}\u{31b}\u{306b}\u{436}=\u{41b}\u{5e0}\u{3071}\u{64d}v\u{634}\u{317}\u{33c}\u{44f}"),
        ("\u{307f}\u{15c}\u{647}\u{170}\u{170}\u{343}\u{301}\u{356}\u{cd}\u{12d}\u{3c6}\u{662}\u{369}", "\u{307f}s\u{647}uuii\u{3c6}\u{662}", "092c22a9", "\u{307f}\u{15c}\u{647}\u{170}\u{170}\u{343}\u{301}\u{356}\u{cd}\u{12d}\u{3c6}\u{662}\u{369}"),
        ("\u{4e1f}\u{341}\u{f0}\u{307e}\u{17b}\u{3050}\u{3083}\u{630}\u{395}\u{313}\u{164}\u{f2}\u{134}\u{150}\u{138}\u{3a3}\u{625}\u{41b}\u{ac0b}\u{4e1e}\u{307f}\u{15e}\u{344}\u{427}\u{fb}Pn\u{178}\u{4e0c}\u{3045}\u{3042}\u{4e1e}\u{90e}\u{c2}\u{908}\u{3af}\u{308}\u{306e}H\u{5e3}\u{5e9}\u{918}\u{391}\u{14f}\u{102}\u{339}\u{307f}\u{17a}\u{3bc}T\u{304d}\u{144}\u{3a8}0\u{3042}\u{3b8}yS\u{30c}\u{ac20}\u{10c}\u{5de}\u{430}$\u{5b9}r\u{416}\u{398}\u{413}\u{3050}\u{3ad}\u{5e4}\u{906}\u{327}\u{306d}\u{173}\u{631}\u{3082}Q\u{113}", "\u{4e1f}\u{f0}\u{307e}z\u{304f}\u{3083}\u{630}\u{3b5}tojo\u{138}\u{3c3}\u{627}\u{43b}\u{1100}\u{1161}\u{11b2}\u{4e1e}\u{307f}s\u{447}upny\u{4e0c}\u{3045}\u{3042}\u{4e1e}\u{90e}a\u{908}\u{3b9}\u{306e}h\u{5e3}\u{5e9}\u{918}\u{3b1}oa\u{307f}z\u{3bc}t\u{304d}n\u{3c8}0\u{3042}\u{3b8}ys\u{1100}\u{1162}\u{11ab}c\u{5de}\u{430}r\u{436}\u{3b8}\u{433}\u{304f}\u{3b5}\u{5e4}\u{906}\u{306d}u\u{631}\u{3082}qe", "ef815b9c", "\u{4e1f}\u{341}\u{f0}\u{307e}\u{17b}\u{3050}\u{3083}\u{630}\u{395}\u{313}\u{164}\u{f2}\u{134}\u{150}\u{138}\u{3a3}\u{625}\u{41b}\u{ac0b}\u{4e1e}\u{307f}\u{15e}\u{344}\u{427}\u{fb}Pn\u{178}\u{4e0c}\u{3045}\u{3042}\u{4e1e}\u{90e}\u{c2}\u{908}\u{3af}\u{308}\u{306e}H\u{5e3}"),
        ("\u{63d}\u{304e}\u{36b}\u{346}\u{3bb}\u{5b6}x\u{3058}\u{304a}\u{4e02}\u{3c6}\u{ac1a}\u{63f}\u{33a}\u{5d3}\u{335}\u{62b}\u{16a}\u{94b}\u{137}\u{645}\u{4e05}\u{f3}\u{140}\u{159}&\u{42d}\u{939}\u{3069}\u{307c}\u{db}\u{17d}\u{62a}\u{327}\u{4e02}\u{339}\u{200e}\u{34a}\u{15f}\u{94a}\u{dc}\u{d9}\u{945}\u{e5}\u{44b}\u{15d}\u{3b8}\u{2160}", "\u{63d}\u{304d}\u{3bb}x\u{3057}\u{304a}\u{4e02}\u{3c6}\u{1100}\u{1161}\u{11c1}\u{63f}\u{5d3}\u{62b}u\u{94b}k\u{645}\u{4e05}o\u{140}r\u{44d}\u{939}\u{3068}\u{307b}uz\u{62a}\u{4e02}s\u{94a}uua\u{44b}s\u{3b8}\u{2170}", "cbb1301e", "\u{63d}\u{304e}\u{36b}\u{346}\u{3bb}\u{5b6}x\u{3058}\u{304a}\u{4e02}\u{3c6}\u{ac1a}\u{63f}\u{33a}\u{5d3}\u{335}\u{62b}\u{16a}\u{94b}\u{137}\u{645}\u{4e05}\u{f3}\u{140}\u{159}&\u{42d}\u{939}\u{3069}\u{307c}\u{db}\u{17d}\u{62a}\u{327}\u{4e02}\u{339}\u{200e}\u{34a}\u{15f}\u{94a}"),
        ("\u{161}\u{31b}\u{3be}\u{4e20}\u{fa}\u{5bc}\u{ac15}\u{ce}\u{321}\u{307d}\u{629}\u{947}((\u{640}\u{5ea}\u{3b0}\u{3064}\u{14e}\u{ac11}\u{4e1e}\u{920}'\u{306c}\u{64b}\u{92d}\u{c5}\u{ac0b}\u{3083}\u{111}\u{335}\u{306d}\u{42c}\u{920}\u{5da}\u{15f}\u{f3}\u{101}\u{3051}\u{16a}\u{13f}\u{ac17}\u{436}\u{157}\u{ff}\u{4e06}\u{940}0\u{5b2}\u{31d}\u{3091}\u{355}\u{358}\u{4e20}\u{305c}\u{664}\u{15b}\u{327}\u{149}\u{ac06}q\u{f3}\u{4e0a}\u{3081}\u{63d}\u{5de}\u{e3}\u{5c}\u{ac15}\u{36d}\u{918}\u{426}S\u{39f}\u{306f}\u{fd}\u{935}\u{ac05}\u{621}\u{3074}\u{90a}\u{3052}\u{912}%\u{368}\u{636}\u{434}\u{3088}\u{112}\u{63e}\u{3073}\u{3055}\u{31d}\u{5dc}\u{cf}\u{4e10}\u{325}\u{200d}\u{305c}\u{f2}\u{341}\u{660}\u{136}p\u{90a}\u{3bd}\u{90a}\u{ce}\u{430}\u{90c}\u{359}\u{3c6}\u{628}", "s\u{3be}\u{4e20}u\u{1100}\u{1161}\u{11bc}i\u{307b}\u{629}\u{640}\u{5ea}\u{3c5}\u{3064}o\u{1100}\u{1161}\u{11b8}\u{4e1e}\u{920}\u{306c}\u{92d}a\u{1100}\u{1161}\u{11b2}\u{3083}\u{111}\u{306d}\u{44c}\u{920}\u{5da}soa\u{3051}u\u{140}\u{1100}\u{1161}\u{11be}\u{436}ry\u{4e06}\u{940}0\u{3091}\u{4e20}\u{305b}\u{664}s\u{149}\u{1100}\u{1161}\u{11ad}qo\u{4e0a}\u{3081}\u{63d}\u{5de}a\u{1100}\u{1161}\u{11bc}\u{918}\u{446}s\u{3bf}\u{306f}y\u{935}\u{1100}\u{1161}\u{11ac}\u{621}\u{3072}\u{90a}\u{3051}", "f963791d", "\u{161}\u{31b}\u{3be}\u{4e20}\u{fa}\u{5bc}\u{ac15}\u{ce}\u{321}\u{307d}\u{629}\u{947}((\u{640}\u{5ea}\u{3b0}\u{3064}\u{14e}\u{ac11}\u{4e1e}\u{920}'\u{306c}\u{64b}\u{92d}\u{c5}\u{ac0b}\u{3083}\u{111}\u{335}\u{306d}\u{42c}\u{920}\u{5da}\u{15f}\u{f3}\u{101}\u{3051}\u{16a}"),
        ("\u{90c}\u{5df}\u{306f}\u{90d}\u{915}y\u{919}\u{44f}\u{f9}\u{3067}\u{3090}\u{921}\u{907}.\u{307d}\u{10c}\u{175}\u{16a}\u{13a}\u{63e}\u{156}\u{14b}\u{43b}\u{90e}\u{3042}\u{3a3}\u{3064}\u{43d}\u{3096}\u{341}\u{398}\u{44d}\u{31d}\u{306e}\u{91f}\u{4e1f}\u{319}\u{35e}\u{5df}\u{948}\u{3049}\u{e7}\u{91d}\u{90d}%\u{5b8}\u{35a}\u{424}\u{3044}\u{ac19}\u{39c}\u{4e16}\u{104}.\u{3063}\u{3073}T\u{cd}\u{32f}n>\u{cb}\u{ec}\u{200f}\u{ee}\u{305e}\u{39a}\u{91e}\u{355}\u{cd}\u{de}\u{31c}\u{318}\u{ca}\u{3060}\u{349}\u{5b9}\u{3ba}\u{108}b\u{ce}\u{ac03}\u{5b3}a\u{5e8}\u{64d}\u{ac08}\u{3083}\u{c3}\u{132}\u{5bc}\u{5bb}\u{ac0a}\u{3c8}M\u{304e}\u{138}\u{93f}\u{116}\u{64f}\u{94b}\u{321}\u{32f}\u{3062}\u{944}\u{3b6}\u{3c1}\u{f0}\u{339}\u{94b}\u{3b9}", "\u{90c}\u{5df}\u{306f}\u{90d}\u{915}y\u{919}\u{44f}u\u{3066}\u{3090}\u{921}\u{907}\u{307b}cwul\u{63e}r\u{14b}\u{43b}\u{90e}\u{3042}\u{3c3}\u{3064}\u{43d}\u{3096}\u{3b8}\u{44d}\u{306e}\u{91f}\u{4e1f}\u{5df}\u{3049}c\u{91d}\u{90d}\u{444}\u{3044}\u{1100}\u{1161}\u{11c0}\u{3bc}\u{4e16}a\u{3063}\u{3072}tineii\u{305d}\u{3ba}\u{91e}i\u{fe}e\u{305f}\u{3ba}cbi\u{1100}\u{1161}\u{11aa}a\u{5e8}\u{1100}\u{1161}\u{11af}\u{3083}a\u{133}\u{1100}\u{1161}\u{11b1}\u{3c8}", "fe74ebe1", "\u{90c}\u{5df}\u{306f}\u{90d}\u{915}y\u{919}\u{44f}\u{f9}\u{3067}\u{3090}\u{921}\u{907}.\u{307d}\u{10c}\u{175}\u{16a}\u{13a}\u{63e}\u{156}\u{14b}\u{43b}\u{90e}\u{3042}\u{3a3}\u{3064}\u{43d}\u{3096}\u{341}\u{398}\u{44d}\u{31d}\u{306e}\u{91f}\u{4e1f}\u{319}\u{35e}\u{5df}\u{948}"),
        ("\u{e7}\u{3086}\u{923}\u{d7}\u{92d}\u{11f}\u{3bd}\u{35d}\u{f8}\u{41b}\u{3c0}\u{39c}\u{306c}\u{649}\u{393}\u{3b6}\u{4e13}\u{932}c\u{3b9}\u{307f}\u{179}\u{d7}\u{d7}\u{335}\u{4e00}\u{4e07}\u{176}\u{141}\u{17d}e\u{32b}\u{3b0}\u{3077}\u{90b}\u{152}\u{307a}\u{928}\u{31c}\u{3ae}\u{31a}\u{db}\u{5dd}\u{42b}\u{22}\u{349}", "c\u{3086}\u{923}\u{92d}g\u{3bd}\u{f8}\u{43b}\u{3c0}\u{3bc}\u{306c}\u{649}\u{3b3}\u{3b6}\u{4e13}\u{932}c\u{3b9}\u{307f}z\u{4e00}\u{4e07}y\u{142}ze\u{3c5}\u{3075}\u{90b}\u{153}\u{3078}\u{928}\u{3b7}u\u{5dd}\u{44b}", "dd46b26f", "\u{e7}\u{3086}\u{923}\u{d7}\u{92d}\u{11f}\u{3bd}\u{35d}\u{f8}\u{41b}\u{3c0}\u{39c}\u{306c}\u{649}\u{393}\u{3b6}\u{4e13}\u{932}c\u{3b9}\u{307f}\u{179}\u{d7}\u{d7}\u{335}\u{4e00}\u{4e07}\u{176}\u{141}\u{17d}e\u{32b}\u{3b0}\u{3077}\u{90b}\u{152}\u{307a}\u{928}\u{31c}\u{3ae}"),
        ("\u{90e}\u{133}\u{669}\u{2460}\u{3a3}\u{166}\u{146}\u{43a}\u{3b7}\u{344}\u{3ad}\u{639}\u{443}\u{3ba}\u{ac11}\u{637}\u{620}\u{4e1a}.\u{319}\u{3b3}\u{33e}\u{638}\u{938}\u{306}\u{2460}S\u{36d}\u{43a}{\u{3051}\u{304b}\u{5b3}%p\u{3b2}\u{306}\u{322}l\u{172}\u{90c}\u{cc}\u{33e}\u{306a}\u{304e}\u{129}\u{ac10}\u{36b}\u{122}\u{92a}\u{ce}\u{361}\u{3041}\u{33e}\u{15e}\u{ed}\u{13f}\u{3071}\u{ac18}\u{2028}\u{422}\u{118}\u{62f}\u{ac17}\u{64e}\u{447}T\u{445}k\u{3000}\u{ac19}\u{34c}\u{125}\u{929}\u{5de}\u{943}\u{62f}\u{393}\u{32d}\u{35c}X\u{305c}G\u{447}\u{ac1c}\u{419}\u{ac0d}\u{ac18}\u{660}\u{3aa}\u{104}\u{905}\u{623}\u{364}\u{5e5}\u{e8}\u{175}\u{302}\u{124}\u{f0}\u{4e03}\u{94a}\u{304d}\u{3b5}\u{ac1e}\u{914}", "\u{90e}\u{133}\u{669}\u{2460}\u{3c3}\u{167}n\u{43a}\u{3b7}\u{3b5}\u{639}\u{443}\u{3ba}\u{1100}\u{1161}\u{11b8}\u{637}\u{620}\u{4e1a}\u{3b3}\u{638}\u{938}\u{2460}s\u{43a}\u{3051}\u{304b}p\u{3b2}lu\u{90c}i\u{306a}\u{304d}i\u{1100}\u{1161}\u{11b7}g\u{92a}i\u{3041}si\u{140}\u{306f}\u{1100}\u{1161}\u{11bf}\u{442}e\u{62f}\u{1100}\u{1161}\u{11be}\u{447}t\u{445}k\u{1100}\u{1161}\u{11c0}h\u{928}\u{5de}\u{62f}\u{3b3}x\u{305b}g\u{447}\u{1100}\u{1162}\u{438}\u{1100}\u{1161}\u{11b4}\u{1100}\u{1161}", "5ae18d0a", "\u{90e}\u{133}\u{669}\u{2460}\u{3a3}\u{166}\u{146}\u{43a}\u{3b7}\u{344}\u{3ad}\u{639}\u{443}\u{3ba}\u{ac11}\u{637}\u{620}\u{4e1a}.\u{319}\u{3b3}\u{33e}\u{638}\u{938}\u{306}\u{2460}S\u{36d}\u{43a}{\u{3051}\u{304b}\u{5b3}%p\u{3b2}\u{306}\u{322}l\u{172}"),
        ("\u{3062}\u{3042}\u{34d}\u{32e}\u{5b6}", "\u{3061}\u{3042}", "87e10ec6", "\u{3062}\u{3042}\u{34d}\u{32e}\u{5b6}"),
        ("\u{305c}\u{5e4}\u{ff}\u{3c5}\u{10e}\u{c1}\u{ac08}\u{930}\u{15b}\u{924}\u{149}\u{42a}\u{108}\u{31f}\u{324}\u{36c}Z\u{4e1a}\u{304d}\u{31a}\u{118}\u{ac14}\u{3c9}\u{631}D\u{11b}\u{440}Y\u{ac13}\u{159}\u{3069}\u{305c}\u{f7}\u{3a1}\u{324}O\u{f9}\u{31f}M\u{41f}\u{3c9}\u{305b}\u{41f}\u{909}\u{4e03}\u{143}\u{4e06}\u{156}\u{309}z!\u{170}\u{3a9}\u{922}\u{139}\u{913}\u{16f}\u{312}\u{147}", "\u{305b}\u{5e4}y\u{3c5}da\u{1100}\u{1161}\u{11af}\u{930}s\u{924}\u{149}\u{44a}cz\u{4e1a}\u{304d}e\u{1100}\u{1161}\u{11bb}\u{3c9}\u{631}de\u{440}y\u{1100}\u{1161}\u{11ba}r\u{3068}\u{305b}\u{3c1}oum\u{43f}\u{3c9}\u{305b}\u{43f}\u{909}\u{4e03}n\u{4e06}rzu\u{3c9}\u{922}l\u{913}un", "ccfc18e9", "\u{305c}\u{5e4}\u{ff}\u{3c5}\u{10e}\u{c1}\u{ac08}\u{930}\u{15b}\u{924}\u{149}\u{42a}\u{108}\u{31f}\u{324}\u{36c}Z\u{4e1a}\u{304d}\u{31a}\u{118}\u{ac14}\u{3c9}\u{631}D\u{11b}\u{440}Y\u{ac13}\u{159}\u{3069}\u{305c}\u{f7}\u{3a1}\u{324}O\u{f9}\u{31f}M\u{41f}"),
        ("\u{5e2}\u{135}\u{396}\u{34a}\u{ac10}\u{906}\u{337}\u{136}\u{3064}\u{ac1d}\u{336}\u{5d0}\u{305a}\u{3077}\u{444}\u{136}\u{124}\u{178}\u{12f}\u{44b}\u{34f}\u{444}\u{442}\u{ac20}&\u{306}\u{115}@\u{436}\u{14e}\u{329}\u{353}\u{3088}\u{15c}\u{644}\u{639}\u{907}\u{32f}\u{3069}\u{35c}Q\u{921}\u{151}\u{f3}\u{4e1e}\u{3092}\u{123}\u{3066}\u{4e0e}z\u{312}\u{5d0}\u{10c}\u{351}\u{4e01}\u{c2}\u{90a}\u{102}\u{622}\u{171}\u{905}\u{d9}\u{5d9}\u{3066}n\u{907}\u{359}o\u{160}\u{650}\u{3067}\u{5ea}\u{3081}\u{908}\u{124}\u{90d}\u{638}\u{332}\u{3000}\u{163}\u{425}d\u{648}\u{5d6}\u{ac1d}h\u{17e}\u{32e}&\u{418}\u{35b}\u{34c}\u{164}\u{43c}z\u{c2}\u{3058}\u{361}\u{3092}\u{e9}\u{94a}\u{306}\u{ac14}\u{ac0a}\u{666}\u{905}\u{91e}\u{3091}\u{5e7}\u{313}\u{14a}\u{3081}l\u{918}\u{151}", "\u{5e2}j\u{3b6}\u{1100}\u{1161}\u{11b7}\u{906}k\u{3064}\u{1100}\u{1162}\u{11a8}\u{5d0}\u{3059}\u{3075}\u{444}khyi\u{44b}\u{444}\u{442}\u{1100}\u{1162}\u{11ab}e\u{436}o\u{3088}s\u{644}\u{639}\u{907}\u{3068}q\u{921}oo\u{4e1e}\u{3092}g\u{3066}\u{4e0e}z\u{5d0}c\u{4e01}a\u{90a}a\u{627}u\u{905}u\u{5d9}\u{3066}n\u{907}os\u{3066}\u{5ea}\u{3081}\u{908}h\u{90d}\u{638}t\u{445}d\u{648}\u{5d6}\u{1100}\u{1162}\u{11a8}hz\u{438}t", "a038152e", "\u{5e2}\u{135}\u{396}\u{34a}\u{ac10}\u{906}\u{337}\u{136}\u{3064}\u{ac1d}\u{336}\u{5d0}\u{305a}\u{3077}\u{444}\u{136}\u{124}\u{178}\u{12f}\u{44b}\u{34f}\u{444}\u{442}\u{ac20}&\u{306}\u{115}@\u{436}\u{14e}\u{329}\u{353}\u{3088}\u{15c}\u{644}\u{639}\u{907}\u{32f}\u{3069}\u{35c}"),
        ("\u{337}L\u{3072}\u{36d}\u{d0}\u{660}\u{ac19}\u{d8}a\u{63e}\u{137}\u{430}\u{5d0}\u{f8}\u{10d}~b\u{f4}\u{122}\u{43c}\u{44a}\u{12f}\u{200d}\u{3ab}\u{f6}\u{3a2}\u{4e1c}\u{3080}\u{ee}\u{300}\u{3068}\u{3a2}\u{330}\u{3085}\u{4e11}", "l\u{3072}\u{f0}\u{660}\u{1100}\u{1161}\u{11c0}\u{f8}a\u{63e}k\u{430}\u{5d0}\u{f8}cbog\u{43c}\u{44a}i\u{3c5}o\u{4e1c}\u{3080}i\u{3068}\u{3085}\u{4e11}", "21c935ff", "\u{337}L\u{3072}\u{36d}\u{d0}\u{660}\u{ac19}\u{d8}a\u{63e}\u{137}\u{430}\u{5d0}\u{f8}\u{10d}~b\u{f4}\u{122}\u{43c}\u{44a}\u{12f}\u{200d}\u{3ab}\u{f6}\u{3a2}\u{4e1c}\u{3080}\u{ee}\u{300}\u{3068}\u{3a2}\u{330}\u{3085}\u{4e11}"),
        ("\u{311}\u{32d}\u{3057}\u{342}\u{340}\u{429}\u{946}\u{131}\u{15d}\u{63d}\u{5e4}\u{44c}\u{140}\u{177}\u{41a}\u{dc}\u{30b}\u{c7}\u{356}F\u{3042}\u{421}\u{11b}\u{624}\u{3041}\u{632}\u{3a3}\u{5dc}\u{d9}\u{153}\u{35e}\u{3a9}\u{44e}\u{43b}\u{39f}_\u{90f}\u{5d2}\u{395}\u{119}\u{3045}\u{35f}\u{91f}\u{392}\u{333}\u{f0}\u{4e06}\u{42c}P\u{632}\u{92a}\u{3079}{\u{34f}\u{64b}c\u{422}\u{3000}\u{669}\u{4e1b}\u{304}\u{427}\u{35b}\u{92e}\u{de}\u{3058}\u{fc}\u{3043}\u{305f}\u{667}\u{933}\u{424}\u{311}\u{ac00}\u{324}\u{c6}\u{3050}\u{3065}F\u{35c}\u{1f3fd}\u{5d1}\u{399}\u{155}\u{4e20}\u{ed}\u{4e19}N\u{155}\u{3ab}\u{309}", "\u{3057}\u{449}\u{131}s\u{63d}\u{5e4}\u{44c}\u{140}y\u{43a}ucf\u{3042}\u{441}e\u{648}\u{3041}\u{632}\u{3c3}\u{5dc}u\u{153}\u{3c9}\u{44e}\u{43b}\u{3bf}\u{90f}\u{5d2}\u{3b5}e\u{3045}\u{91f}\u{3b2}\u{f0}\u{4e06}\u{44c}p\u{632}\u{92a}\u{3078}c\u{442}\u{669}\u{4e1b}\u{447}\u{92e}\u{fe}\u{3057}u\u{3043}\u{305f}\u{667}\u{933}\u{444}\u{1100}\u{1161}\u{e6}\u{304f}\u{3064}f\u{5d1}\u{3b9}r\u{4e20}i\u{4e19}nr\u{3c5}", "d324740a", "\u{311}\u{32d}\u{3057}\u{342}\u{340}\u{429}\u{946}\u{131}\u{15d}\u{63d}\u{5e4}\u{44c}\u{140}\u{177}\u{41a}\u{dc}\u{30b}\u{c7}\u{356}F\u{3042}\u{421}\u{11b}\u{624}\u{3041}\u{632}\u{3a3}\u{5dc}\u{d9}\u{153}\u{35e}\u{3a9}\u{44e}\u{43b}\u{39f}_\u{90f}\u{5d2}\u{395}\u{119}"),
        ("\u{5b9}\u{3ad}\u{3042}\u{432}\u{3051}\u{430}\u{3073}\u{324}\u{3086}\u{929}", "\u{3b5}\u{3042}\u{432}\u{3051}\u{430}\u{3072}\u{3086}\u{928}", "095fef28", "\u{5b9}\u{3ad}\u{3042}\u{432}\u{3051}\u{430}\u{3073}\u{324}\u{3086}\u{929}"),
        ("E\u{5b7}\u{ed}\u{10a}\u{22}\u{a0}\u{11e}\u{30b}\u{31c}\u{12a}\u{bd}\u{3046}\u{158}\u{ac11}\u{15b}\u{926}\u{44d}\u{3077}\u{3092}\u{304c}\u{925}\u{632}\u{304d}\u{140}\u{ea}\u{12e}\u{d9}\u{641}\u{4e1d}C\u{41e}\u{5b5}e\u{308}\u{645}\u{639}\u{120}\u{36d}\u{4e06}\u{d2}c\u{12f}\u{3088}s\u{5ea}^\u{3087}:\u{3b4}\u{c7}\u{31f}\u{645}\u{3bf}\u{343}\u{912}\u{646}\u{3095}\u{3089}\u{2170}\u{31d}\u{1f44b}\u{626}\u{308d}\u{340}\u{4e12}\u{34d}\u{ec}\u{15f}Y\u{39f}\u{308f}\u{174}\u{34e}\u{34e}", "eicgi\u{bd}\u{3046}r\u{1100}\u{1161}\u{11b8}s\u{926}\u{44d}\u{3075}\u{3092}\u{304b}\u{925}\u{632}\u{304d}\u{140}eiu\u{641}\u{4e1d}c\u{43e}e\u{645}\u{639}g\u{4e06}oci\u{3088}s\u{5ea}\u{3087}\u{3b4}c\u{645}\u{3bf}\u{912}\u{646}\u{3095}\u{3089}\u{2170}\u{64a}\u{308d}\u{4e12}isy\u{3bf}\u{308f}w", "84a6bebb", "E\u{5b7}\u{ed}\u{10a}\u{22} \u{11e}\u{30b}\u{31c}\u{12a}\u{bd}\u{3046}\u{158}\u{ac11}\u{15b}\u{926}\u{44d}\u{3077}\u{3092}\u{304c}\u{925}\u{632}\u{304d}\u{140}\u{ea}\u{12e}\u{d9}\u{641}\u{4e1d}C\u{41e}\u{5b5}e\u{308}\u{645}\u{639}\u{120}\u{36d}\u{4e06}\u{d2}"),
        ("\u{421}8\u{349}\u{d2}M\u{4e13}\u{44e}\u{322}\u{111}\u{308f}\u{ed}\u{4e15}\u{651}\u{34a}\u{5e5}\u{5b8}\u{35d}\u{304a}\u{142}\u{306e}\u{150}3\u{c2}\u{176}\u{42d}e\u{921}\u{321}\u{936}\u{4e08}\u{42a}\u{3ad}\u{dd}\u{907}\u{3c3}\u{107}\u{5d8}\u{308c}3g\u{943}\u{3055}\u{3084}\u{934}\u{125}\u{175}\u{418}\u{925}P\u{413}\u{ac0f}\u{13e}\u{305f}K\u{3074}\u{ac18}\u{119}u\u{ac17}\u{5b7}\u{157}\u{939}\u{3084}\u{432}\u{200e}\u{106}\u{447}\u{644}\u{64b}\u{304e}\u{669}\u{307e}\u{3094}\u{12f}\u{128}\u{3052}\u{41f}\u{3b1}c:\u{3094}\u{306d}o\u{624}\u{5d6}\u{91e}\u{12c}\u{10d}\u{fc}\u{ac0a}\u{639}\u{c3}\u{34e}", "\u{441}8om\u{4e13}\u{44e}\u{111}\u{308f}i\u{4e15}\u{5e5}\u{304a}\u{142}\u{306e}o3ay\u{44d}e\u{921}\u{936}\u{4e08}\u{44a}\u{3b5}y\u{907}\u{3c3}c\u{5d8}\u{308c}3g\u{3055}\u{3084}\u{933}hw\u{438}\u{925}p\u{433}\u{1100}\u{1161}\u{11b6}l\u{305f}k\u{3072}\u{1100}\u{1161}\u{11bf}eu\u{1100}\u{1161}\u{11be}r\u{939}\u{3084}\u{432}c\u{447}\u{644}\u{304d}\u{669}\u{307e}\u{3046}ii\u{3051}\u{43f}\u{3b1}c\u{3046}\u{306d}o\u{648}\u{5d6}\u{91e}", "87dfd463", "\u{421}8\u{349}\u{d2}M\u{4e13}\u{44e}\u{322}\u{111}\u{308f}\u{ed}\u{4e15}\u{651}\u{34a}\u{5e5}\u{5b8}\u{35d}\u{304a}\u{142}\u{306e}\u{150}3\u{c2}\u{176}\u{42d}e\u{921}\u{321}\u{936}\u{4e08}\u{42a}\u{3ad}\u{dd}\u{907}\u{3c3}\u{107}\u{5d8}\u{308c}3g"),
        ("\u{39a}\u{4e13}\u{5e5}\u{c4}\u{5dc}\u{128}\u{64b}B\u{124}M\u{3095}\u{413}\u{360}\u{e3}\u{664}\u{3081}\u{946}\u{d0}N\u{12f}7\u{5b3}C\u{2460}\u{1f44b}\u{176}\u{5e1}\u{4e13}\u{4e0a}\u{3074}\u{3058}\u{3057}\u{355}\u{4e0d}\u{31d}\u{359}\u{d0}\u{652}\u{914}\u{930}\u{10d}\u{ac0f}\u{ac16}\u{12a}\u{3067}\u{32f}\u{915}\u{905}\u{ac14}\u{141}\u{63f}\u{170}\u{360}\u{17c}\u{d4}\u{421}\u{633}\u{318}\u{147}\u{124}\u{320}\u{648}\u{932}\u{442}\u{ac20}\u{634})\u{646}\u{3a4}\u{929}\u{948}\u{ac15}\u{3054}\u{911}\u{41e}\u{35b}\u{64a}\u{3a1}]\u{5b3}\u{166}\u{db}\u{ac10}\u{354}\u{120}\u{33f}\u{353}F\u{3b0}\u{5b9}\u{3c3}\u{91e}\u{34c}\u{c3}\u{313}n_\u{628}\u{422}\u{42e}\u{ac05}\u{635}\u{94d}\u{c1}\u{115}{\u{dd}\u{14f}\u{326}O\u{3068}\u{365}\u{ac0b}\u{4e0c}", "\u{3ba}\u{4e13}\u{5e5}a\u{5dc}ibhm\u{3095}\u{433}a\u{664}\u{3081}\u{f0}ni7c\u{2460}y\u{5e1}\u{4e13}\u{4e0a}\u{3072}\u{3057}\u{3057}\u{4e0d}\u{f0}\u{914}\u{930}c\u{1100}\u{1161}\u{11b6}\u{1100}\u{1161}\u{11bd}i\u{3066}\u{915}\u{905}\u{1100}\u{1161}\u{11bb}\u{142}\u{63f}uzo\u{441}\u{633}nh\u{648}\u{932}\u{442}\u{1100}\u{1162}\u{11ab}\u{634}\u{646}\u{3c4}\u{928}\u{1100}\u{1161}\u{11bc}\u{3053}\u{911}\u{43e}\u{64a}\u{3c1}\u{167}u\u{1100}\u{1161}\u{11b7}gf\u{3c5}", "95483b67", "\u{39a}\u{4e13}\u{5e5}\u{c4}\u{5dc}\u{128}\u{64b}B\u{124}M\u{3095}\u{413}\u{360}\u{e3}\u{664}\u{3081}\u{946}\u{d0}N\u{12f}7\u{5b3}C\u{2460}\u{1f44b}\u{176}\u{5e1}\u{4e13}\u{4e0a}\u{3074}\u{3058}\u{3057}\u{355}\u{4e0d}\u{31d}\u{359}\u{d0}\u{652}\u{914}"),
        ("\u{630}\u{3a5}\u{648}\u{125}\u{397}\u{161}\u{4e09}\u{169}\u{946}\u{17d}\u{90c}\u{f8}\u{30f}5\u{420}\u{4e1d}\u{44a}\u{13d}\u{12b}\u{915}\u{305e}\u{3071}\u{90c}\u{138}\u{3059}+\u{10b}\u{3085}\u{343}\u{12e}\u{200f}\u{118}\u{ac02}\u{3072}\u{39d}\u{3084}\u{30d}\u{42c}\u{de}\u{5d3}\u{307c}\u{336}\u{5e9}\u{637}\u{137}\u{361}\u{90a}\u{415}\u{420}\u{3b2}\u{5df}\u{3a3}\u{639}\u{10b}\u{e0}\u{128}", "\u{630}\u{3c5}\u{648}h\u{3b7}s\u{4e09}uz\u{90c}\u{f8}5\u{440}\u{4e1d}\u{44a}li\u{915}\u{305d}\u{306f}\u{90c}\u{138}\u{3059}c\u{3085}ie\u{1100}\u{1161}\u{11a9}\u{3072}\u{3bd}\u{3084}\u{44c}\u{fe}\u{5d3}\u{307b}\u{5e9}\u{637}k\u{90a}\u{435}\u{440}\u{3b2}\u{5df}\u{3c3}\u{639}cai", "33e23d5c", "\u{630}\u{3a5}\u{648}\u{125}\u{397}\u{161}\u{4e09}\u{169}\u{946}\u{17d}\u{90c}\u{f8}\u{30f}5\u{420}\u{4e1d}\u{44a}\u{13d}\u{12b}\u{915}\u{305e}\u{3071}\u{90c}\u{138}\u{3059}+\u{10b}\u{3085}\u{343}\u{12e}\u{200f}\u{118}\u{ac02}\u{3072}\u{39d}\u{3084}\u{30d}\u{42c}\u{de}\u{5d3}"),
        ("p\u{14f}\u{326}^\u{33d}\u{923}b\u{156}\u{44d}N\u{4e19}\u{36e}\u{30a}\u{359}\u{108}\u{ac0b}\u{361}\u{ac18},\u{3a2}\u{114}\u{162}\u{306}\u{144}t\u{42d}\u{43c}\u{eb}\u{661}\u{15f}\u{90d}\u{ac07}\u{ac16}\u{306b}\u{c2}\u{324}\u{92c}\u{122}\u{e8}\u{422}\u{5e1}\u{354}+\u{307b}\u{15b}\u{439}\u{921}\u{35e}\u{364}\u{301}\u{104}\u{4e06}\u{421}\u{4e20}\u{307}\u{ac0c}\u{3059}\u{dd}\u{415}\u{3bb}{\u{305a}\u{133}/\u{3076}\u{152}\u{411}\u{306d}\u{316}\u{436}\u{5b5}\u{440}\u{3087}\u{323}\u{36b}\u{5d6}\u{4e01}\u{4e06}\u{c9}\u{94d}E\u{35a}\u{3a8}\u{62b}\u{908}\u{11c}\u{429}l\u{e3}\u{178}\u{449}\u{130}\u{92c}tR\u{3071}\u{e2}p\u{445}\u{ac07}\u{109}\u{645}\u{923}\u{320}\u{36b}", "po\u{923}br\u{44d}n\u{4e19}c\u{1100}\u{1161}\u{11b2}\u{1100}\u{1161}\u{11bf}etnt\u{44d}\u{43c}e\u{661}s\u{90d}\u{1100}\u{1161}\u{11ae}\u{1100}\u{1161}\u{11bd}\u{306b}a\u{92c}ge\u{442}\u{5e1}\u{307b}s\u{438}\u{921}a\u{4e06}\u{441}\u{4e20}\u{1100}\u{1161}\u{11b3}\u{3059}y\u{435}\u{3bb}\u{3059}\u{133}\u{3075}\u{153}\u{431}\u{306d}\u{436}\u{440}\u{3087}\u{5d6}\u{4e01}\u{4e06}ee\u{3c8}\u{62b}\u{908}g\u{449}lay\u{449}i\u{92c}tr", "b2a32f28", "p\u{14f}\u{326}^\u{33d}\u{923}b\u{156}\u{44d}N\u{4e19}\u{36e}\u{30a}\u{359}\u{108}\u{ac0b}\u{361}\u{ac18},\u{3a2}\u{114}\u{162}\u{306}\u{144}t\u{42d}\u{43c}\u{eb}\u{661}\u{15f}\u{90d}\u{ac07}\u{ac16}\u{306b}\u{c2}\u{324}\u{92c}\u{122}\u{e8}\u{422}"),
        ("\u{647}\u{ce}\u{913}v\u{f8}*\u{3b9}\u{350}\u{3a2}\u{919}s\u{305c}\u{4e1d}\u{3043}\u{33a}\u{446}\u{3086}\u{323}\u{42f}\u{da}\u{642}\u{ac19}\u{5b7}\u{e0}\u{308}\u{154}\u{304d}\u{4e19}", "\u{647}i\u{913}v\u{f8}\u{3b9}\u{919}s\u{305b}\u{4e1d}\u{3043}\u{446}\u{3086}\u{44f}u\u{642}\u{1100}\u{1161}\u{11c0}ar\u{304d}\u{4e19}", "cc1fec79", "\u{647}\u{ce}\u{913}v\u{f8}*\u{3b9}\u{350}\u{3a2}\u{919}s\u{305c}\u{4e1d}\u{3043}\u{33a}\u{446}\u{3086}\u{323}\u{42f}\u{da}\u{642}\u{ac19}\u{5b7}\u{e0}\u{308}\u{154}\u{304d}\u{4e19}"),
        ("\u{31a}\u{329}", "", "811c9dc5", "\u{31a}\u{329}"),
        ("\u{200e}\u{145}\u{3080}\u{391}\u{926}\u{326}\u{200f}\u{d5}\u{126}\u{3088}\u{3068}\u{3065}\u{11a}\u{667}\u{64d}\u{16c}\u{3aa}\u{439}\u{448}s\u{11b}\u{32a}\u{306}\u{329}i\u{104}\u{5b8}\u{200c}l\u{31e}\u{948}\u{3bc}\u{31e}\u{92e}\u{ac04}\u{90c}\u{927}\u{309}\u{fd}\u{3095} \u{15f}\u{425}\u{ac12}\u{ac12}\u{909}\u{4e14}\u{3051}\u{3068}", "n\u{3080}\u{3b1}\u{926}o\u{127}\u{3088}\u{3068}\u{3064}e\u{667}u\u{3b9}\u{438}\u{448}seial\u{3bc}\u{92e}\u{1100}\u{1161}\u{11ab}\u{90c}\u{927}y\u{3095}s\u{445}\u{1100}\u{1161}\u{11b9}\u{1100}\u{1161}\u{11b9}\u{909}\u{4e14}\u{3051}\u{3068}", "ba079c15", "\u{200e}\u{145}\u{3080}\u{391}\u{926}\u{326}\u{200f}\u{d5}\u{126}\u{3088}\u{3068}\u{3065}\u{11a}\u{667}\u{64d}\u{16c}\u{3aa}\u{439}\u{448}s\u{11b}\u{32a}\u{306}\u{329}i\u{104}\u{5b8}\u{200c}l\u{31e}\u{948}\u{3bc}\u{31e}\u{92e}\u{ac04}\u{90c}\u{927}\u{309}\u{fd}\u{3095}"),
        ("\u{fc}\u{5e2}\u{923}\u{908}\u{307e}\u{305}\u{3a3}\u{30c}j\u{36b}\u{4e0b}\u{946}\u{3088}\u{667}\u{161}\u{629}\u{933}\u{915}\u{399}\u{433}\u{4e1d}\u{91f}#\u{3060}\u{648}\u{103}\u{5dd}\u{910}\u{d2}\u{41a}\u{660}\u{105}\u{4e07}\u{3059}\u{333}\u{fe}\u{90d}\u{334}\u{5e2}\u{437}\u{624}\u{ed}\u{3084}\u{44b}\u{90b}\u{36e}\u{17d}\u{120}\u{424}\u{3b4}\u{17a}\u{4e00}\u{ac1e}\u{fd}\u{14b}\u{132}\u{64d}", "u\u{5e2}\u{923}\u{908}\u{307e}\u{3c3}j\u{4e0b}\u{3088}\u{667}s\u{629}\u{933}\u{915}\u{3b9}\u{433}\u{4e1d}\u{91f}\u{305f}\u{648}a\u{5dd}\u{910}o\u{43a}\u{660}a\u{4e07}\u{3059}\u{fe}\u{90d}\u{5e2}\u{437}\u{648}i\u{3084}\u{44b}\u{90b}zg\u{444}\u{3b4}z\u{4e00}\u{1100}\u{1162}\u{11a9}y\u{14b}\u{133}", "de248025", "\u{fc}\u{5e2}\u{923}\u{908}\u{307e}\u{305}\u{3a3}\u{30c}j\u{36b}\u{4e0b}\u{946}\u{3088}\u{667}\u{161}\u{629}\u{933}\u{915}\u{399}\u{433}\u{4e1d}\u{91f}#\u{3060}\u{648}\u{103}\u{5dd}\u{910}\u{d2}\u{41a}\u{660}\u{105}\u{4e07}\u{3059}\u{333}\u{fe}\u{90d}\u{334}\u{5e2}\u{437}"),
        ("\u{5b6}\u{3052}\u{34b}#\u{d2}\u{307e}\u{36a}\u{43e}\u{3063}\u{105}\u{166}\u{399}\u{ac17}\u{361}\u{930}\u{ac03}\u{f0}\u{3092}\u{ff}\u{418}\u{3064}\u{122}\u{301}w\u{3c4}\u{158}\u{35b}\u{4e18}\u{42d}\u{5b5}\u{420}\u{916}\u{635}\u{156}\u{302}\u{323}\u{907}\u{120}\u{11a}\u{912}\u{932}g\u{303}\u{92f}\u{ac02}\u{158}\u{42f}\u{316}\u{308}\u{645}\u{3059}\u{41c}{\u{112}\u{5dd}\u{3b6}-\u{432}\u{426}\u{3042}\u{643}\u{132}\u{fc}\u{36e}\u{91c}\u{62d}\u{303}\u{154}\u{937}\u{11c}\u{128}\u{3b3}\u{3c9}\u{13b}\u{664}!\u{3063}\u{ac07}\u{117}\u{344}\u{3048}\u{152}\u{d1}\u{162}\u{112}\u{3b8}\u{4e05}\u{643}\u{104}8\u{3054}\u{3058}3\u{410}\u{32b}\u{43f}\u{945}\u{449}5\u{ac0d}\u{4e1e}\u{913}\u{120}\u{3aa}\u{c6}\u{328}\u{308e}`m\u{ee}\u{12a}", "\u{3051}o\u{307e}\u{43e}\u{3063}a\u{167}\u{3b9}\u{1100}\u{1161}\u{11be}\u{930}\u{1100}\u{1161}\u{11aa}\u{f0}\u{3092}y\u{438}\u{3064}gw\u{3c4}r\u{4e18}\u{44d}\u{440}\u{916}\u{635}r\u{907}ge\u{912}\u{932}g\u{92f}\u{1100}\u{1161}\u{11a9}r\u{44f}\u{645}\u{3059}\u{43c}e\u{5dd}\u{3b6}\u{432}\u{446}\u{3042}\u{643}\u{133}u\u{91c}\u{62d}r\u{937}gi\u{3b3}\u{3c9}l\u{664}\u{3063}\u{1100}\u{1161}\u{11ae}e\u{3048}\u{153}nte\u{3b8}\u{4e05}\u{643}a8\u{3053}", "88c703cd", "\u{5b6}\u{3052}\u{34b}#\u{d2}\u{307e}\u{36a}\u{43e}\u{3063}\u{105}\u{166}\u{399}\u{ac17}\u{361}\u{930}\u{ac03}\u{f0}\u{3092}\u{ff}\u{418}\u{3064}\u{122}\u{301}w\u{3c4}\u{158}\u{35b}\u{4e18}\u{42d}\u{5b5}\u{420}\u{916}\u{635}\u{156}\u{302}\u{323}\u{907}\u{120}\u{11a}\u{912}"),
        ("", "", "811c9dc5", ""),
        ("\u{369}\u{30f}\u{3be}\u{179}\u{631}\u{4e04}\u{3b2}\u{319}\u{162}\u{338}\u{931}\u{3ba}u\u{426}\u{3096}\u{3ad}\u{346}\u{445}\u{da}\u{43a}\u{14c}\u{3c4}\u{105}\u{90b}\u{944}\u{63c}\u{328}\u{392}\u{637}\u{14f}\u{11c}\u{178}\u{3bf}\u{d4}\u{665}\u{120}\u{44b}\u{135}\u{d0}\u{43b}\u{326}\u{3067}\u{e0}\u{622}\u{146}b\u{3065}\u{39c}8\u{4e18}\u{345}\u{fa}\u{ac0b}L\u{35c}\u{427}\u{138}\u{154}J\u{91a}\u{133}\u{908}\u{36c}\u{5d4}\u{3083}\u{927}\u{116}\u{625}\u{c4}\u{ac09}\u{928}\u{90e}\u{101}\u{c3}\u{30e}\u{937}*\u{428}\u{174}\u{914}\u{650}\u{140}M\u{660}\u{307e}\u{625}\u{349}\u{36e}\u{5de}\u{e3}\u{152}\u{315}\u{3ae}\u{100}\u{143}\u{e4}\u{628}\u{5d0}\u{33e}\u{3090}\u{305e}\u{917}\u{1f3fd}4\u{fe}\u{305a}\u{11d}\u{411}\u{433}\u{cf}\u{353}7\u{13b}\u{167}\u{36d}\u{3066}", "\u{3be}z\u{631}\u{4e04}\u{3b2}t\u{930}\u{3ba}u\u{446}\u{3096}\u{3b5}\u{445}u\u{43a}o\u{3c4}a\u{90b}\u{63c}\u{3b2}\u{637}ogy\u{3bf}o\u{665}g\u{44b}j\u{f0}\u{43b}\u{3066}a\u{627}nb\u{3064}\u{3bc}8\u{4e18}u\u{1100}\u{1161}\u{11b2}l\u{447}\u{138}rj\u{91a}\u{133}\u{908}\u{5d4}\u{3083}\u{927}e\u{627}a\u{1100}\u{1161}\u{11b0}\u{928}\u{90e}aa\u{937}\u{448}w\u{914}\u{140}m\u{660}\u{307e}\u{627}\u{5de}a\u{153}\u{3b7}", "e214e249", "\u{369}\u{30f}\u{3be}\u{179}\u{631}\u{4e04}\u{3b2}\u{319}\u{162}\u{338}\u{931}\u{3ba}u\u{426}\u{3096}\u{3ad}\u{346}\u{445}\u{da}\u{43a}\u{14c}\u{3c4}\u{105}\u{90b}\u{944}\u{63c}\u{328}\u{392}\u{637}\u{14f}\u{11c}\u{178}\u{3bf}\u{d4}\u{665}\u{120}\u{44b}\u{135}\u{d0}\u{43b}"),
        ("\u{ac06}\u{f1}\u{5d9}\u{344}\u{3077}\u{167}\u{625}\u{448}\u{355}\u{5b3}\u{4e13}\u{3a4}\u{642}\u{5d0}\u{3066}\u{34c}\u{33e}\u{905}\u{1f44b}\u{100}\u{308c}T\u{636}\u{ac0c}\u{113}\u{4e20}\u{11b}\u{3b7}\u{90a}\u{5e2}\u{d7}\u{10c}\u{324}\u{308a}\u{341}\u{308a}m\u{3061}\u{12a}\u{4e16}\u{3be}\u{ac17}\u{43b}\u{160}\u{3a8}\u{3082}\u{c6}\u{3047}\u{101}\u{4e1c}\u{3079}\u{118}\u{41a}\u{5e8}\u{316}\u{10f}\u{343}\u{13f}\u{36c}\u{167}\u{3b7}\u{164}\u{ac05}\u{10e}\u{108}\u{34a}\u{312}c\u{116}\u{14d}\u{4e0f}\u{415}\u{4e1e}\u{423}\u{104}\u{13c}\u{ac13}\u{42a}D\u{624}\u{d9}\u{307e}k\u{931}\u{347}\u{307}\u{3058}\u{357}\u{4e16}\u{43a}\u{307d}\u{33c}\u{172}3\u{3084}\u{646}\u{167}\u{150}\u{92b}\u{3095}\u{3c2}4\u{1f3fd}\u{90f}\u{159}\u{90a}\u{344}\u{418}\u{3093}\u{651}\u{398}", "\u{1100}\u{1161}\u{11ad}n\u{5d9}\u{3075}\u{167}\u{627}\u{448}\u{4e13}\u{3c4}\u{642}\u{5d0}\u{3066}\u{905}a\u{308c}t\u{636}\u{1100}\u{1161}\u{11b3}e\u{4e20}e\u{3b7}\u{90a}\u{5e2}c\u{308a}\u{308a}m\u{3061}i\u{4e16}\u{3be}\u{1100}\u{1161}\u{11be}\u{43b}s\u{3c8}\u{3082}\u{e6}\u{3047}a\u{4e1c}\u{3078}e\u{43a}\u{5e8}d\u{140}\u{167}\u{3b7}t\u{1100}\u{1161}\u{11ac}dcceo\u{4e0f}\u{435}\u{4e1e}\u{443}al\u{1100}\u{1161}\u{11ba}\u{44a}d\u{648}u\u{307e}k\u{930}", "f9fcddb0", "\u{ac06}\u{f1}\u{5d9}\u{344}\u{3077}\u{167}\u{625}\u{448}\u{355}\u{5b3}\u{4e13}\u{3a4}\u{642}\u{5d0}\u{3066}\u{34c}\u{33e}\u{905}\u{1f44b}\u{100}\u{308c}T\u{636}\u{ac0c}\u{113}\u{4e20}\u{11b}\u{3b7}\u{90a}\u{5e2}\u{d7}\u{10c}\u{324}\u{308a}\u{341}\u{308a}m\u{3061}\u{12a}"),
        ("\u{34e}\u{304b}\u{33d}\u{39e}\u{3096}\u{431}\u{623}\u{630}\u{ac19}\u{3093}\u{34a}\u{13c}\u{942}\u{3ae}\u{ee}\u{ac1e}\u{3ab}\u{10a}<.\u{92c}\u{e5}\u{c0}\u{35b}\u{42c}\u{137}g\u{923}\u{e2}\u{2170}\u{3085}\u{346}\u{36e}", "\u{304b}\u{3be}\u{3096}\u{431}\u{627}\u{630}\u{1100}\u{1161}\u{11c0}\u{3093}l\u{3b7}i\u{1100}\u{1162}\u{11a9}\u{3c5}c\u{92c}aa\u{44c}kg\u{923}a\u{2170}\u{3085}", "424241c9", "\u{34e}\u{304b}\u{33d}\u{39e}\u{3096}\u{431}\u{623}\u{630}\u{ac19}\u{3093}\u{34a}\u{13c}\u{942}\u{3ae}\u{ee}\u{ac1e}\u{3ab}\u{10a}<.\u{92c}\u{e5}\u{c0}\u{35b}\u{42c}\u{137}g\u{923}\u{e2}\u{2170}\u{3085}\u{346}\u{36e}"),
        ("\u{10f}\u{149}\u{5d3}\u{920}\u{43f}\u{3ad}\u{437}\u{92b}\u{305c}\u{365}\u{22}\u{640}\u{e8}\u{3041}\u{633}\u{90b}\u{30e}\u{e3}\u{365}\u{638}\u{321}\u{304e}\u{34b}\u{ac16}\u{94a}\u{333}\u{35b}\u{439}\u{306d}\u{3078}\u{c6}\u{39b}O\u{443}\u{175}Z\u{438}\u{641}", "d\u{149}\u{5d3}\u{920}\u{43f}\u{3b5}\u{437}\u{92b}\u{305b}\u{640}e\u{3041}\u{633}\u{90b}a\u{638}\u{304d}\u{1100}\u{1161}\u{11bd}\u{94a}\u{438}\u{306d}\u{3078}\u{e6}\u{3bb}o\u{443}wz\u{438}\u{641}", "686c37ad", "\u{10f}\u{149}\u{5d3}\u{920}\u{43f}\u{3ad}\u{437}\u{92b}\u{305c}\u{365}\u{22}\u{640}\u{e8}\u{3041}\u{633}\u{90b}\u{30e}\u{e3}\u{365}\u{638}\u{321}\u{304e}\u{34b}\u{ac16}\u{94a}\u{333}\u{35b}\u{439}\u{306d}\u{3078}\u{c6}\u{39b}O\u{443}\u{175}Z\u{438}\u{641}"),
        ("3\u{e7}\u{912}\u{d1}\u{150}=\u{10b}\u{5e3}\u{640}\u{3c9}\u{44c}\u{63a}\u{343}\u{418}\u{12e}\u{17b}\u{ac16}\u{5d6}\u{626}\u{628}\u{90f}\u{c4}\u{927}\u{3b1}\u{138}\u{949}^\u{d6}\u{306e}b\u{324}\u{136}\u{5dd}\u{364}\u{420})\u{356}&\u{3c5}i\u{4e0c}X\u{149}\u{325}\u{ac0b}\u{916}\u{22}\u{34c}\u{651}\u{f3}\u{306d}\u{13f}\u{304b}\u{445}\u{cc}\u{395}\u{d7}\u{437}\u{306e}\u{325}H\u{913})\u{4e14}<\u{306e}O\u{5e9}\u{167}\u{ac06}v\u{144}\u{399}", "3c\u{912}noc\u{5e3}\u{640}\u{3c9}\u{44c}\u{63a}\u{438}iz\u{1100}\u{1161}\u{11bd}\u{5d6}\u{64a}\u{628}\u{90f}a\u{927}\u{3b1}\u{138}\u{949}o\u{306e}bk\u{5dd}\u{440}\u{3c5}i\u{4e0c}x\u{149}\u{1100}\u{1161}\u{11b2}\u{916}o\u{306d}\u{140}\u{304b}\u{445}i\u{3b5}\u{437}\u{306e}h\u{913}\u{4e14}\u{306e}o\u{5e9}\u{167}\u{1100}\u{1161}\u{11ad}vn\u{3b9}", "44920c9d", "3\u{e7}\u{912}\u{d1}\u{150}=\u{10b}\u{5e3}\u{640}\u{3c9}\u{44c}\u{63a}\u{343}\u{418}\u{12e}\u{17b}\u{ac16}\u{5d6}\u{626}\u{628}\u{90f}\u{c4}\u{927}\u{3b1}\u{138}\u{949}^\u{d6}\u{306e}b\u{324}\u{136}\u{5dd}\u{364}\u{420})\u{356}&\u{3c5}i"),
        ("\u{31d}\u{31c}\u{357}\u{325}\u{fe}\u{200d}\u{3096}\u{643}\u{5bb}\u{200d}\u{445}\u{e3}\u{5d1}\u{5e8}\u{3a1}\u{ac18}\u{3a1}K\u{307e}\u{4e15}\u{136}\u{908}\u{e7}\u{175}\u{62a}\u{62d}\u{5e6}#\u{650}\u{3a5}\u{305e}\u{306d}\u{317}7\u{440}\u{34a}\u{31e}\u{e3}\u{64e}\u{109}\u{3a8}\u{329};\u{3052}\u{3083}\u{5b4}\u{364}\u{3051}\u{d0}\u{42a}\u{cf}K\u{2028}\u{5ea}\u{909}\u{3071}\u{146}\u{356}\u{147}\u{ac03}\u{304f}\u{64d}\u{320}\u{ec}y\u{3bd}\u{161}", "\u{fe}\u{3096}\u{643}\u{445}a\u{5d1}\u{5e8}\u{3c1}\u{1100}\u{1161}\u{11bf}\u{3c1}k\u{307e}\u{4e15}k\u{908}cw\u{62a}\u{62d}\u{5e6}\u{3c5}\u{305d}\u{306d}7\u{440}ac\u{3c8}\u{3051}\u{3083}\u{3051}\u{f0}\u{44a}ik\u{5ea}\u{909}\u{306f}nn\u{1100}\u{1161}\u{11aa}\u{304f}iy\u{3bd}s", "62761e88", "\u{31d}\u{31c}\u{357}\u{325}\u{fe}\u{200d}\u{3096}\u{643}\u{5bb}\u{200d}\u{445}\u{e3}\u{5d1}\u{5e8}\u{3a1}\u{ac18}\u{3a1}K\u{307e}\u{4e15}\u{136}\u{908}\u{e7}\u{175}\u{62a}\u{62d}\u{5e6}#\u{650}\u{3a5}\u{305e}\u{306d}\u{317}7\u{440}\u{34a}\u{31e}\u{e3}\u{64e}\u{109}"),
        ("\u{664}\u{ac1e}\u{156}\u{14f}\u{638}\u{42b}\u{42f}\u{4e07}\u{154}\u{3087}\u{16f}\u{922}\u{4e02}\u{ee}\u{3aa}\u{11e}\u{661}\u{ac06}\u{3a1}\u{64a}\u{936}L1\u{625},\u{31f}\u{420}\u{ee}\u{5c}\u{316}\u{91b}%\u{64b}\u{135}\u{30e}\u{ac17}\u{3085}U\u{128}\u{34d}\u{39e}\u{94c}\u{ac00}\u{306b}\u{35a}\u{ea}\u{ac18}\u{141}\u{3095}\u{c9}\u{34f}b\u{352}\u{4e0c}T\u{43e}\u{642}\u{352}1\u{627}\u{3b4}\u{5e0}\u{64e}\u{444}Px\u{4e05}\u{330}\u{415}\u{10f}\u{39b}z\u{393}\u{e9}\u{907}2\u{5b1}\u{303}\u{94b}\u{648}\u{3a4}o\u{338}=\u{3c8}\u{5e8}\u{360}\u{152}\u{627}\u{330}!\u{2170}\u{308f}\u{424}\u{3045}\u{116}\u{906}t", "\u{664}\u{1100}\u{1162}\u{11a9}ro\u{638}\u{44b}\u{44f}\u{4e07}r\u{3087}u\u{922}\u{4e02}i\u{3b9}g\u{661}\u{1100}\u{1161}\u{11ad}\u{3c1}\u{64a}\u{936}l1\u{627}\u{440}i\u{91b}j\u{1100}\u{1161}\u{11be}\u{3085}ui\u{3be}\u{94c}\u{1100}\u{1161}\u{306b}e\u{1100}\u{1161}\u{11bf}\u{142}\u{3095}eb\u{4e0c}t\u{43e}\u{642}1\u{627}\u{3b4}\u{5e0}\u{444}px\u{4e05}\u{435}d\u{3bb}z\u{3b3}e\u{907}2\u{94b}\u{648}\u{3c4}o\u{3c8}\u{5e8}\u{153}\u{627}\u{2170}", "167fd79d", "\u{664}\u{ac1e}\u{156}\u{14f}\u{638}\u{42b}\u{42f}\u{4e07}\u{154}\u{3087}\u{16f}\u{922}\u{4e02}\u{ee}\u{3aa}\u{11e}\u{661}\u{ac06}\u{3a1}\u{64a}\u{936}L1\u{625},\u{31f}\u{420}\u{ee}\u{5c}\u{316}\u{91b}%\u{64b}\u{135}\u{30e}\u{ac17}\u{3085}U\u{128}\u{34d}"),
        ("_H\u{174}\u{36b}\u{5de}]\u{124}\u{e0}&\u{5d1}\u{e7}\u{912}\u{660}\u{ac03}\u{3091}\u{410}\u{3bb}\u{339}\u{16d}\u{304e}\u{326}\u{90e}\u{3a9}4\u{105}\u{648}\u{5e0}\u{359}\u{fa}\u{4e0d}\u{3058}\u{430}\u{44a}\u{63f}\u{395}\u{d8}\u{10e}\u{638}\u{3a7}\u{930}\u{307d}\u{926}\u{4e0a}_I\u{5de}\u{146}\u{157}\u{d8}\u{4e00}\u{3ab}\u{5c}\u{438}\u{f1}\u{10e}7\u{929}\u{ac0b}\u{36d}\u{302}\u{3b8}\u{36b}\u{141}\u{368}\u{36f}\u{647}\u{35a}\u{90f}\u{634}\u{14e}\u{3b5}\u{4e10}\u{42a}\u{31e}\u{439}\u{35a}\u{112}\u{4e10}\u{410}\u{413}\u{94b}\u{366}\u{3b5}\u{36c}\u{652}\u{427}\u{16a}\u{3057}\u{301}\u{445}\u{5bc}\u{32e}\u{652}\u{335}\u{3061}\u{63a}\u{3066}", "hw\u{5de}ha\u{5d1}c\u{912}\u{660}\u{1100}\u{1161}\u{11aa}\u{3091}\u{430}\u{3bb}u\u{304d}\u{90e}\u{3c9}4a\u{648}\u{5e0}u\u{4e0d}\u{3057}\u{430}\u{44a}\u{63f}\u{3b5}\u{f8}d\u{638}\u{3c7}\u{930}\u{307b}\u{926}\u{4e0a}i\u{5de}nr\u{f8}\u{4e00}\u{3c5}\u{438}nd7\u{928}\u{1100}\u{1161}\u{11b2}\u{3b8}\u{142}\u{647}\u{90f}\u{634}o\u{3b5}\u{4e10}\u{44a}\u{438}e\u{4e10}\u{430}\u{433}\u{94b}\u{3b5}\u{447}u\u{3057}\u{445}\u{3061}\u{63a}\u{3066}", "077fb37d", "_H\u{174}\u{36b}\u{5de}]\u{124}\u{e0}&\u{5d1}\u{e7}\u{912}\u{660}\u{ac03}\u{3091}\u{410}\u{3bb}\u{339}\u{16d}\u{304e}\u{326}\u{90e}\u{3a9}4\u{105}\u{648}\u{5e0}\u{359}\u{fa}\u{4e0d}\u{3058}\u{430}\u{44a}\u{63f}\u{395}\u{d8}\u{10e}\u{638}\u{3a7}\u{930}"),
        ("X\u{305e}\u{3a6}\u{15f}\u{4e15}\u{f8}\u{634}\u{3073}\u{151}\u{113}\u{917}[\u{323}m\u{ac01}\u{3089}m\u{647}\u{41f}\u{d9}\u{111}\u{130}\u{93f}\u{3069}\u{d3}\u{432}\u{4e13}\u{62a}\u{5d4}\u{3b3}\u{396}\u{3090}\u{94d}\u{ec}\u{35b}\u{122}d\u{442}\u{4e1c}\u{905}\u{14b}\u{132}\u{3046}\u{3b4}\u{328}9\u{909}\u{144}\u{915}\u{636}\u{417}\u{92a}\u{3ab}\u{30d}\u{93e}\u{32d}\u{91d}\u{3b4}\u{c8}\u{305e}\u{41b}\u{91f}\u{3c6}:\u{178}9n\u{621}:\u{331}\u{5b8}\u{142}\u{4e18}0\u{922}L\u{36f}\u{306f}\u{919}\u{94a}|\u{5e0}\u{10f}\u{640}\u{3048}\u{13d}\u{666}\u{304e}\u{338}\u{366}\u{3041}\u{33a}B\u{111}\u{5b2}y\u{108}3\u{668}k \u{115}\u{11b}\u{428}", "x\u{305d}\u{3c6}s\u{4e15}\u{f8}\u{634}\u{3072}oe\u{917}m\u{1100}\u{1161}\u{11a8}\u{3089}m\u{647}\u{43f}u\u{111}i\u{93f}\u{3068}o\u{432}\u{4e13}\u{62a}\u{5d4}\u{3b3}\u{3b6}\u{3090}igd\u{442}\u{4e1c}\u{905}\u{14b}\u{133}\u{3046}\u{3b4}9\u{909}n\u{915}\u{636}\u{437}\u{92a}\u{3c5}\u{93e}\u{91d}\u{3b4}e\u{305d}\u{43b}\u{91f}\u{3c6}y9n\u{621}\u{142}\u{4e18}0\u{922}l\u{306f}\u{919}\u{94a}\u{5e0}d\u{640}\u{3048}l\u{666}\u{304d}\u{3041}b\u{111}", "164ce2b8", "X\u{305e}\u{3a6}\u{15f}\u{4e15}\u{f8}\u{634}\u{3073}\u{151}\u{113}\u{917}[\u{323}m\u{ac01}\u{3089}m\u{647}\u{41f}\u{d9}\u{111}\u{130}\u{93f}\u{3069}\u{d3}\u{432}\u{4e13}\u{62a}\u{5d4}\u{3b3}\u{396}\u{3090}\u{94d}\u{ec}\u{35b}\u{122}d\u{442}\u{4e1c}\u{905}"),
        ("\u{5ba}\u{11a}\u{416}\u{dc}\u{42e}\u{641}\u{5e6}\u{346}e\u{fc}\u{36e}\u{ac00}\u{315}\u{429}\u{ee}\u{ac07}\u{364}\u{3092}\u{30e}\u{43b}\u{d2}\u{126}\u{633}\u{650}\u{92a}\u{641}4\u{5b1})\u{c8}\u{108}\u{cd}\u{322}\u{1f44b}\u{35e}\u{90b}\u{32d}\u{5b9}\u{641}\u{946}\u{4e12}\u{3c1}\u{119}\u{4e13}\u{e2}\u{930}\u{347}\u{62e}\u{330}\u{323}\u{39b}\u{d2}\u{304c}\u{153}\u{107}\u{14e}M\u{ac07}\u{341}z\u{bd}\u{42b}\u{4e1f}\u{906}\u{f5}\u{eb}\u{177}\u{931}\u{43d}\u{14f}.\u{300}\u{d3}\u{35f}\u{3065}\u{305}\u{3083}\u{35a}\u{172}\u{63b}\u{4e01}\u{927}\u{42c}\u{343}\u{17b}\u{34e}\u{13e}\u{924}\u{5d5}\u{3042}\u{ec}\u{3c3}\u{632}\u{4e1d}\u{320}\u{331}\u{13d}\u{349},\u{312}\u{333}\u{d0}\u{62c}\u{4e11}\u{945}\u{33a}\u{30e}C\u{333}\u{428}", "e\u{436}u\u{44e}\u{641}\u{5e6}eu\u{1100}\u{1161}\u{449}i\u{1100}\u{1161}\u{11ae}\u{3092}\u{43b}o\u{127}\u{633}\u{92a}\u{641}4eci\u{90b}\u{641}\u{4e12}\u{3c1}e\u{4e13}a\u{930}\u{62e}\u{3bb}o\u{304b}\u{153}com\u{1100}\u{1161}\u{11ae}z\u{bd}\u{44b}\u{4e1f}\u{906}oey\u{930}\u{43d}oo\u{3064}\u{3083}u\u{63b}\u{4e01}\u{927}\u{44c}zl\u{924}\u{5d5}\u{3042}i\u{3c3}\u{632}\u{4e1d}l\u{f0}\u{62c}\u{4e11}c\u{448}", "e8974381", "\u{5ba}\u{11a}\u{416}\u{dc}\u{42e}\u{641}\u{5e6}\u{346}e\u{fc}\u{36e}\u{ac00}\u{315}\u{429}\u{ee}\u{ac07}\u{364}\u{3092}\u{30e}\u{43b}\u{d2}\u{126}\u{633}\u{650}\u{92a}\u{641}4\u{5b1})\u{c8}\u{108}\u{cd}\u{322}\u{1f44b}\u{35e}\u{90b}\u{32d}\u{5b9}\u{641}"),
        ("\u{429}\u{3b7}\u{91f}\u{648}\u{154}\u{3060}\u{648}\u{3060}\u{936}\u{330}\u{646}\u{942}\u{635}\u{17a}\u{92b}\u{3c4}\u{5b1}\u{332}\u{316}\u{200b}\u{128}\u{3c8}\u{33c}\u{eb}\u{36b}\u{ac06}\u{4e0e}\u{41d}\u{3068}\u{150}d\u{344}\u{5b1}\u{341}\u{41a}\u{43d}\u{936}\u{440}\u{326}\u{906}\u{933}\u{438}\u{64b}\u{365}\u{391}\u{131}\u{90a}", "\u{449}\u{3b7}\u{91f}\u{648}r\u{305f}\u{648}\u{305f}\u{936}\u{646}\u{635}z\u{92b}\u{3c4}i\u{3c8}e\u{1100}\u{1161}\u{11ad}\u{4e0e}\u{43d}\u{3068}od\u{43a}\u{43d}\u{936}\u{440}\u{906}\u{933}\u{438}\u{3b1}\u{131}\u{90a}", "e3ede953", "\u{429}\u{3b7}\u{91f}\u{648}\u{154}\u{3060}\u{648}\u{3060}\u{936}\u{330}\u{646}\u{942}\u{635}\u{17a}\u{92b}\u{3c4}\u{5b1}\u{332}\u{316}\u{200b}\u{128}\u{3c8}\u{33c}\u{eb}\u{36b}\u{ac06}\u{4e0e}\u{41d}\u{3068}\u{150}d\u{344}\u{5b1}\u{341}\u{41a}\u{43d}\u{936}\u{440}\u{326}\u{906}"),
        ("\u{42d}\u{63a}\u{5b9}\u{663}\u{e3};\u{3096}\u{300}\u{3a7}\u{908}\u{332}\u{306a}\u{4e19}\u{5da}", "\u{44d}\u{63a}\u{663}a\u{3096}\u{3c7}\u{908}\u{306a}\u{4e19}\u{5da}", "da86d7a1", "\u{42d}\u{63a}\u{5b9}\u{663}\u{e3};\u{3096}\u{300}\u{3a7}\u{908}\u{332}\u{306a}\u{4e19}\u{5da}"),
        ("\u{11f}\u{5b9}\u{150}[\u{5bc}\u{416}\u{f8}\u{433}y\u{331}\u{da}\u{92f}\u{ac20}\u{922}y\u{945}\u{924}\u{3071}\u{130}\u{fd}\u{ac15}\u{10a}\u{308}\u{200e}i\u{138}\u{3071}\u{3065}\u{3048}\u{33a}\u{c7}\u{14a}\u{304d}\u{10b}\u{944}\u{356}\u{922}\u{90e}\u{5b7}\u{307b}\u{22}\u{116}\u{36b}\u{938}\u{39d}\u{5d6}\u{651}\u{651}\u{ff10}\u{f3}Q1\u{5d5}\u{331}\u{c9}\u{631}\u{4e11}\u{308c}\u{f0}\u{36c}\u{149}\u{31f}\u{31e}\u{669}\u{ac12}\u{351}@\u{ed}\u{93e}\u{c8}\u{13f}\u{306}\u{922}\u{12d}", "go\u{436}\u{f8}\u{433}yu\u{92f}\u{1100}\u{1162}\u{11ab}\u{922}y\u{924}\u{306f}iy\u{1100}\u{1161}\u{11bc}ci\u{138}\u{306f}\u{3064}\u{3048}c\u{14b}\u{304d}c\u{922}\u{90e}\u{307b}e\u{938}\u{3bd}\u{5d6}\u{ff10}oq1\u{5d5}e\u{631}\u{4e11}\u{308c}\u{f0}\u{149}\u{669}\u{1100}\u{1161}\u{11b9}i\u{93e}e\u{140}\u{922}i", "de89e5e3", "\u{11f}\u{5b9}\u{150}[\u{5bc}\u{416}\u{f8}\u{433}y\u{331}\u{da}\u{92f}\u{ac20}\u{922}y\u{945}\u{924}\u{3071}\u{130}\u{fd}\u{ac15}\u{10a}\u{308}\u{200e}i\u{138}\u{3071}\u{3065}\u{3048}\u{33a}\u{c7}\u{14a}\u{304d}\u{10b}\u{944}\u{356}\u{922}\u{90e}\u{5b7}\u{307b}"),
        ("\u{34d}\u{651}\u{394}\u{5df}\u{3be}\u{3bf}\u{3088}\u{34c}\u{943}1\u{142}\u{ff10}*(\u{3a6}\u{ac16}\u{367}\u{30d}\u{31a}\u{4e06}\u{3048}\u{434}\u{31d}\u{305f}\u{146}\u{ac14}\u{ac05}\u{30d}\u{347}\u{91f}\u{3ab}\u{42c}\u{164}\u{3050}\u{116}\u{39f}\u{fa}\u{302}\u{ac0d}\u{419}\u{922}\u{307f}\u{32f}9\u{4e10}\u{114}\u{3090}\u{17d}\u{118}", "\u{3b4}\u{5df}\u{3be}\u{3bf}\u{3088}1\u{142}\u{ff10}\u{3c6}\u{1100}\u{1161}\u{11bd}\u{4e06}\u{3048}\u{434}\u{305f}n\u{1100}\u{1161}\u{11bb}\u{1100}\u{1161}\u{11ac}\u{91f}\u{3c5}\u{44c}t\u{304f}e\u{3bf}u\u{1100}\u{1161}\u{11b4}\u{438}\u{922}\u{307f}9\u{4e10}e\u{3090}ze", "f3b0bf49", "\u{34d}\u{651}\u{394}\u{5df}\u{3be}\u{3bf}\u{3088}\u{34c}\u{943}1\u{142}\u{ff10}*(\u{3a6}\u{ac16}\u{367}\u{30d}\u{31a}\u{4e06}\u{3048}\u{434}\u{31d}\u{305f}\u{146}\u{ac14}\u{ac05}\u{30d}\u{347}\u{91f}\u{3ab}\u{42c}\u{164}\u{3050}\u{116}\u{39f}\u{fa}\u{302}\u{ac0d}\u{419}"),
        ("\u{33d}\u{3af}\u{ac0d}\u{102}\u{104}\u{ac0e}\u{4e16}\u{941}\u{4e1d}\u{5b2}\u{5e8}\u{170}\u{909}\u{cb}\u{308b}\u{ed}\u{365}\u{34d}\u{3a0}", "\u{3b9}\u{1100}\u{1161}\u{11b4}aa\u{1100}\u{1161}\u{11b5}\u{4e16}\u{4e1d}\u{5e8}u\u{909}e\u{308b}i\u{3c0}", "b5e821b8", "\u{33d}\u{3af}\u{ac0d}\u{102}\u{104}\u{ac0e}\u{4e16}\u{941}\u{4e1d}\u{5b2}\u{5e8}\u{170}\u{909}\u{cb}\u{308b}\u{ed}\u{365}\u{34d}\u{3a0}"),
        (",\u{f4}\u{649}\u{cd};\u{932};\u{321}8\u{305d}\u{17a}\u{ac1b}\u{431}\u{14e}\u{62e}\u{ac20}\u{666}\u{c4}Y\u{931}'\u{356}\u{126}\u{433}<P\u{ec}y\u{661}\u{a0}\u{42d}\u{33c}\u{4e0f}\u{392}\u{94b}\u{4e00}\u{13a}\u{3088}\u{ca}\u{3a3}\u{638}\u{3055}\u{36d}\u{128}Yn\u{423}\u{308d}\u{3071}\u{3c6}\u{39b}\u{3082}\u{44f}\u{91e}\u{ac01}\u{936}\u{15d}\u{423}J\u{5b9}\u{162}\u{304e}\u{db}\u{42d}\u{3093}\u{646}\u{3078}\u{36e}\u{92e}\u{31a}}\u{ac12}\u{342}\u{396}a\u{121}\u{668}\u{14b}\u{366}\u{12e}\u{394}\u{125}\u{429}\u{92f}\u{366}\u{42f}\u{41c}\u{649}\u{3061}\u{5d2}\u{31a}\u{175}\u{34d}\u{ac14}0\u{448}|", "o\u{649}i\u{932}8\u{305d}z\u{1100}\u{1161}\u{11c2}\u{431}o\u{62e}\u{1100}\u{1162}\u{11ab}\u{666}ay\u{930}\u{127}\u{433}piy\u{661}\u{44d}\u{4e0f}\u{3b2}\u{94b}\u{4e00}l\u{3088}e\u{3c3}\u{638}\u{3055}iyn\u{443}\u{308d}\u{306f}\u{3c6}\u{3bb}\u{3082}\u{44f}\u{91e}\u{1100}\u{1161}\u{11a8}\u{936}s\u{443}jt\u{304d}u\u{44d}\u{3093}\u{646}\u{3078}\u{92e}\u{1100}\u{1161}\u{11b9}\u{3b6}ag\u{668}\u{14b}i\u{3b4}h\u{449}\u{92f}\u{44f}\u{43c}\u{649}\u{3061}", "0b952ad7", ",\u{f4}\u{649}\u{cd};\u{932};\u{321}8\u{305d}\u{17a}\u{ac1b}\u{431}\u{14e}\u{62e}\u{ac20}\u{666}\u{c4}Y\u{931}'\u{356}\u{126}\u{433}<P\u{ec}y\u{661} \u{42d}\u{33c}\u{4e0f}\u{392}\u{94b}\u{4e00}\u{13a}\u{3088}\u{ca}\u{3a3}"),
        ("\u{16f}\u{14a}'\u{32c}f\u{341}\u{c6}\u{41a}\u{3bd}\u{3a1}\u{306b}\u{92e}\u{413}\u{3044}\u{941}\u{c1}\u{307f}\u{64b}\u{121}\u{5e6}\u{fd}\u{4e0f}\u{4e08}\u{329}\u{e5}\u{3044}\u{368}1\u{c0}\u{138}\u{929}\u{14c}\u{3a2}\u{938}\u{36f}\u{342}\u{359}\u{3091}\u{102}\u{db}\u{4e09}\u{3a3}\u{304c}\u{ac07}\u{c3}\u{3062}\u{44d}\u{41e}Z\u{345}\u{16c}_\u{3071}\u{641}\u{146}\u{12d}\u{626}\u{10a}\u{134}\u{646}\u{339}\u{3044}\u{36d}\u{109}\u{16d}\u{3054}\u{2160}\u{3088}\u{ac00}\u{ac20}\u{3087}\u{418}\u{3ab}\u{62c}\u{41b}QO\u{12b}\u{423}\u{428}1\u{c7}\u{4e16}\u{631}\u{2170}$\u{ac03}\u{92a}\u{931}\u{369}", "u\u{14b}f\u{e6}\u{43a}\u{3bd}\u{3c1}\u{306b}\u{92e}\u{433}\u{3044}a\u{307f}g\u{5e6}y\u{4e0f}\u{4e08}a\u{3044}1a\u{138}\u{928}o\u{938}\u{3091}au\u{4e09}\u{3c3}\u{304b}\u{1100}\u{1161}\u{11ae}a\u{3061}\u{44d}\u{43e}zu\u{306f}\u{641}ni\u{64a}cj\u{646}\u{3044}cu\u{3053}\u{2170}\u{3088}\u{1100}\u{1161}\u{1100}\u{1162}\u{11ab}\u{3087}\u{438}\u{3c5}\u{62c}\u{43b}qoi\u{443}\u{448}1c\u{4e16}\u{631}\u{2170}\u{1100}\u{1161}\u{11aa}\u{92a}\u{930}", "ceda2077", "\u{16f}\u{14a}'\u{32c}f\u{341}\u{c6}\u{41a}\u{3bd}\u{3a1}\u{306b}\u{92e}\u{413}\u{3044}\u{941}\u{c1}\u{307f}\u{64b}\u{121}\u{5e6}\u{fd}\u{4e0f}\u{4e08}\u{329}\u{e5}\u{3044}\u{368}1\u{c0}\u{138}\u{929}\u{14c}\u{3a2}\u{938}\u{36f}\u{342}\u{359}\u{3091}\u{102}\u{db}"),
        ("\u{fe}\u{3075}\u{349}\u{921}\u{d2}\u{91a}\u{919}\u{ac0e}0\u{147}\u{109}\u{3051}\u{108}\u{921}\u{937}\u{43a}\u{3bf}\u{ea}\u{930}\u{368}\u{447}u\u{f3}\u{5d7}\u{105}\u{200e}\u{432}\u{3076}\u{10a}\u{306a}\u{f0}3\u{368}\u{124}\u{920}\u{939}\u{309}\u{3049}\u{39e}\u{3060}\u{626}\u{638}\u{434}\u{d2}\u{da}\u{3c8}\u{100}\u{64e}\u{4e04}\u{3b7}\u{33f}\u{3072}\u{3046}\u{3ba}\u{911}\u{e3}\u{16c}\u{142}\u{5e5}", "\u{fe}\u{3075}\u{921}o\u{91a}\u{919}\u{1100}\u{1161}\u{11b5}0nc\u{3051}c\u{921}\u{937}\u{43a}\u{3bf}e\u{930}\u{447}uo\u{5d7}a\u{432}\u{3075}c\u{306a}\u{f0}3h\u{920}\u{939}\u{3049}\u{3be}\u{305f}\u{64a}\u{638}\u{434}ou\u{3c8}a\u{4e04}\u{3b7}\u{3072}\u{3046}\u{3ba}\u{911}au\u{142}\u{5e5}", "87c8c265", "\u{fe}\u{3075}\u{349}\u{921}\u{d2}\u{91a}\u{919}\u{ac0e}0\u{147}\u{109}\u{3051}\u{108}\u{921}\u{937}\u{43a}\u{3bf}\u{ea}\u{930}\u{368}\u{447}u\u{f3}\u{5d7}\u{105}\u{200e}\u{432}\u{3076}\u{10a}\u{306a}\u{f0}3\u{368}\u{124}\u{920}\u{939}\u{309}\u{3049}\u{39e}\u{3060}"),
        ("\u{4e19}^\u{14d}\u{392}\u{32f}\u{159}\u{32d}\u{e9}\u{316}v\u{304a}\u{926}\u{f9}\u{3053}\u{131}\u{664}\u{3af}\u{3c5}\u{319}\u{137}\u{13a})\u{3a9}\u{4e17}\u{323}\u{41a}\u{944}\u{418}\u{17b}\u{326}\u{926}\u{3075}\u{122}\u{5b6}\u{36f}\u{ac07}\u{307a}\u{93e}\u{ff}\u{350}\u{425}\u{5e3}\u{5d1}P\u{945}\u{307}\u{308a}\u{17c}\u{3c6}d\u{5bc}\u{146}\u{91f}\u{3088}\u{90b}\u{cd}\u{333}\u{12b}@\u{90e}\u{665}\u{635}\u{ec}%\u{3065}\u{ac12}\u{440}\u{623}\u{3048}\u{41e}\u{ea}\u{e4}\u{17b}\u{304}\u{391}\u{3c7}\u{d4}\u{90d}\u{156}\u{322}\u{42f}\u{421}\u{94c}\u{92b}I\u{93f}\u{110}\u{663}\u{14c}\u{3090}\u{3ac}\u{64f}\u{ac05}\u{442}\u{938}\u{319}F\u{308b}r\u{413}\u{304}\u{417}\u{413}\u{625}\u{4e1e}", "\u{4e19}o\u{3b2}rev\u{304a}\u{926}u\u{3053}\u{131}\u{664}\u{3b9}\u{3c5}kl\u{3c9}\u{4e17}\u{43a}\u{438}z\u{926}\u{3075}g\u{1100}\u{1161}\u{11ae}\u{3078}\u{93e}y\u{445}\u{5e3}\u{5d1}p\u{308a}z\u{3c6}dn\u{91f}\u{3088}\u{90b}ii\u{90e}\u{665}\u{635}i\u{3064}\u{1100}\u{1161}\u{11b9}\u{440}\u{627}\u{3048}\u{43e}eaz\u{3b1}\u{3c7}o\u{90d}r\u{44f}\u{441}\u{94c}\u{92b}i\u{93f}\u{111}\u{663}o\u{3090}\u{3b1}\u{1100}\u{1161}\u{11ac}\u{442}\u{938}", "9407e4b5", "\u{4e19}^\u{14d}\u{392}\u{32f}\u{159}\u{32d}\u{e9}\u{316}v\u{304a}\u{926}\u{f9}\u{3053}\u{131}\u{664}\u{3af}\u{3c5}\u{319}\u{137}\u{13a})\u{3a9}\u{4e17}\u{323}\u{41a}\u{944}\u{418}\u{17b}\u{326}\u{926}\u{3075}\u{122}\u{5b6}\u{36f}\u{ac07}\u{307a}\u{93e}\u{ff}\u{350}"),
        ("\u{ac01}\u{44b}\u{124}\u{34c}\u{de}\u{30c}\u{446}\u{17a}\u{105}\u{627}\u{391}\u{907}\u{3067}\u{e7}\u{356}\u{1f3fd}\u{322}a\u{662}\u{422}\u{109}\u{f9}M\u{116}\u{103}\u{621}\u{423}\u{632}J\u{dc}\u{346}\u{924}\u{31a}\u{4e1f}\u{ac1d}\u{3086}\u{137}\u{111}", "\u{1100}\u{1161}\u{11a8}\u{44b}h\u{fe}\u{446}za\u{627}\u{3b1}\u{907}\u{3066}ca\u{662}\u{442}cumea\u{621}\u{443}\u{632}ju\u{924}\u{4e1f}\u{1100}\u{1162}\u{11a8}\u{3086}k\u{111}", "1a04d87f", "\u{ac01}\u{44b}\u{124}\u{34c}\u{de}\u{30c}\u{446}\u{17a}\u{105}\u{627}\u{391}\u{907}\u{3067}\u{e7}\u{356}\u{1f3fd}\u{322}a\u{662}\u{422}\u{109}\u{f9}M\u{116}\u{103}\u{621}\u{423}\u{632}J\u{dc}\u{346}\u{924}\u{31a}\u{4e1f}\u{ac1d}\u{3086}\u{137}\u{111}"),
        ("z\u{914}\u{149}\u{154}\u{ac03}?\u{178}\u{416}\u{110}\u{3bd}\u{352}a\u{158}\u{2170}\u{3072}\u{305}\u{314}\u{356}\u{ee}\u{13d}\u{357}\u{631}F\u{f8}\u{c8}\u{3094}\u{63a}\u{152}\u{e1}0\u{165}\u{330}\u{35e}\u{32e}\u{12c}\u{301}\u{935}\u{3061}\u{30f}\u{635}\u{3060}\u{444}G\u{161}\u{3090}\u{3c5}\u{36e}\u{140}\u{5b7}\u{3ad}\u{305e}\u{36d}\u{364}\u{908}\u{433}\u{92f}@\u{ce}\u{3b0}\u{444}\u{3050}\u{3067}\u{12c}\u{3089}\u{43b}\u{3bc}\u{64b}Z\u{4e08}\u{14f}\u{351}\u{4e08}\u{62f}\u{ff10}\u{36d}\u{3a5}\u{5d6}\u{31a}\u{ed}\u{13b}U\u{439}", "z\u{914}\u{149}r\u{1100}\u{1161}\u{11aa}y\u{436}\u{111}\u{3bd}ar\u{2170}\u{3072}il\u{631}f\u{f8}e\u{3046}\u{63a}\u{153}a0ti\u{935}\u{3061}\u{635}\u{305f}\u{444}gs\u{3090}\u{3c5}\u{140}\u{3b5}\u{305d}\u{908}\u{433}\u{92f}i\u{3c5}\u{444}\u{304f}\u{3066}i\u{3089}\u{43b}\u{3bc}z\u{4e08}o\u{4e08}\u{62f}\u{ff10}\u{3c5}\u{5d6}ilu\u{438}", "260af1b3", "z\u{914}\u{149}\u{154}\u{ac03}?\u{178}\u{416}\u{110}\u{3bd}\u{352}a\u{158}\u{2170}\u{3072}\u{305}\u{314}\u{356}\u{ee}\u{13d}\u{357}\u{631}F\u{f8}\u{c8}\u{3094}\u{63a}\u{152}\u{e1}0\u{165}\u{330}\u{35e}\u{32e}\u{12c}\u{301}\u{935}\u{3061}\u{30f}\u{635}"),
        ("\u{c6}\u{335}\u{14b}\u{c9}?\u{64d}\u{178}\u{43d}\u{446}\u{359}\u{445}\u{3082}\u{935}\u{94a}~\u{916}\u{34f}\u{3046}\u{10f}\u{157}\u{b2}8\u{650}\u{4e1a}\u{434}\u{62a}\u{422}\u{318}\u{423}\u{3057}\u{4e0e}\u{d4}\u{3a4}\u{d3}\u{f0}\u{356}\u{c8}\u{db}\u{32f}", "\u{e6}\u{14b}ey\u{43d}\u{446}\u{445}\u{3082}\u{935}\u{94a}\u{916}\u{3046}dr\u{b2}8\u{4e1a}\u{434}\u{62a}\u{442}\u{443}\u{3057}\u{4e0e}o\u{3c4}o\u{f0}eu", "1469157d", "\u{c6}\u{335}\u{14b}\u{c9}?\u{64d}\u{178}\u{43d}\u{446}\u{359}\u{445}\u{3082}\u{935}\u{94a}~\u{916}\u{34f}\u{3046}\u{10f}\u{157}\u{b2}8\u{650}\u{4e1a}\u{434}\u{62a}\u{422}\u{318}\u{423}\u{3057}\u{4e0e}\u{d4}\u{3a4}\u{d3}\u{f0}\u{356}\u{c8}\u{db}\u{32f}"),
        ("\u{4e05}\u{92c}\u{353}\u{149}\u{305d}\u{4e16}\u{627}\u{3067}\u{fb}\u{369}\u{921}\u{4e02}\u{d6}\u{345}\u{304}\u{339}\u{94b}\u{339}\u{15a}yT\u{318}\u{393}5\u{365}X\u{4e08}\u{623}\u{4e1f}\u{3ac}H\u{e9}\u{e4}\u{3041}\u{331}\u{14c}\u{117}", "\u{4e05}\u{92c}\u{149}\u{305d}\u{4e16}\u{627}\u{3066}u\u{921}\u{4e02}o\u{94b}syt\u{3b3}5x\u{4e08}\u{627}\u{4e1f}\u{3b1}hea\u{3041}oe", "08f99727", "\u{4e05}\u{92c}\u{353}\u{149}\u{305d}\u{4e16}\u{627}\u{3067}\u{fb}\u{369}\u{921}\u{4e02}\u{d6}\u{345}\u{304}\u{339}\u{94b}\u{339}\u{15a}yT\u{318}\u{393}5\u{365}X\u{4e08}\u{623}\u{4e1f}\u{3ac}H\u{e9}\u{e4}\u{3041}\u{331}\u{14c}\u{117}"),
        ("\u{ac03}\u{cb}\u{4e1b}\u{395}\u{4e06}\u{301}\u{134}\u{356}\u{5b4}$\u{c7}\u{ce}\u{ac17}\u{64b}\u{3c1}\u{5e8}\u{64a}\u{5e3}\u{43a}\u{3065}ge\u{17a}\u{341}\u{648}\u{14f}\u{ac03}\u{200c}\u{12c}$\u{305c}\u{90f}\u{332}\u{633}6\u{361}\u{11a}\u{5b4}\u{13d}\u{30d}vG\u{d8}\u{305c}\u{3094}\u{4e05}\u{924}\u{3055}\u{2170}\u{167}Z\u{349}\u{147}\u{356}m\u{325}\u{3041}\u{134}\u{42f}\u{92c}\u{641}\u{5b5}\u{ac1b}\u{436}\u{30c}\u{169}\u{397}\u{647}\u{644}\u{630}\u{32d}\u{3ad}\u{911}\u{f1}\u{3083}\u{355}\u{325}\u{d3}\u{443}\u{5b1}\u{3071}\u{3b9}Z\u{145}\u{15c}\u{652}\u{3c7}\u{112}", "\u{1100}\u{1161}\u{11aa}e\u{4e1b}\u{3b5}\u{4e06}jci\u{1100}\u{1161}\u{11be}\u{3c1}\u{5e8}\u{64a}\u{5e3}\u{43a}\u{3064}gez\u{648}o\u{1100}\u{1161}\u{11aa}i\u{305b}\u{90f}\u{633}6elvg\u{f8}\u{305b}\u{3046}\u{4e05}\u{924}\u{3055}\u{2170}\u{167}znm\u{3041}j\u{44f}\u{92c}\u{641}\u{1100}\u{1161}\u{11c2}\u{436}u\u{3b7}\u{647}\u{644}\u{630}\u{3b5}\u{911}n\u{3083}o\u{443}\u{306f}\u{3b9}zns\u{3c7}e", "742f2d3e", "\u{ac03}\u{cb}\u{4e1b}\u{395}\u{4e06}\u{301}\u{134}\u{356}\u{5b4}$\u{c7}\u{ce}\u{ac17}\u{64b}\u{3c1}\u{5e8}\u{64a}\u{5e3}\u{43a}\u{3065}ge\u{17a}\u{341}\u{648}\u{14f}\u{ac03}\u{200c}\u{12c}$\u{305c}\u{90f}\u{332}\u{633}6\u{361}\u{11a}\u{5b4}\u{13d}\u{30d}"),
        ("\u{11f}\u{626}\u{16a}Y\u{928}Y\u{315}\u{3094}\u{4e01}\u{ac03}\u{31a}\u{3085}\u{944}\u{15a}\u{30a}\u{448}\u{306e}\u{42b}\u{3084}\u{ac08}\u{3b1}\u{3c5}\u{3051}\u{362}\u{167}\u{5b2}\u{5d6}\u{e6}\u{3089}\u{14c}\u{3088}\u{ac04}\u{5d4}\u{3047}\u{307a}\u{398}\u{412}\u{ac13}\u{168}P\u{62e}\u{ac18}\u{f3}\u{ac02}\u{93e}\u{635}5\u{103}\u{411}\u{128}\u{334}\u{63a}\u{ee}\u{3094}\u{3b6}", "g\u{64a}uy\u{928}y\u{3046}\u{4e01}\u{1100}\u{1161}\u{11aa}\u{3085}s\u{448}\u{306e}\u{44b}\u{3084}\u{1100}\u{1161}\u{11af}\u{3b1}\u{3c5}\u{3051}\u{167}\u{5d6}\u{e6}\u{3089}o\u{3088}\u{1100}\u{1161}\u{11ab}\u{5d4}\u{3047}\u{3078}\u{3b8}\u{432}\u{1100}\u{1161}\u{11ba}up\u{62e}\u{1100}\u{1161}\u{11bf}o\u{1100}\u{1161}\u{11a9}\u{93e}\u{635}5a\u{431}i\u{63a}i\u{3046}\u{3b6}", "b0d19d3a", "\u{11f}\u{626}\u{16a}Y\u{928}Y\u{315}\u{3094}\u{4e01}\u{ac03}\u{31a}\u{3085}\u{944}\u{15a}\u{30a}\u{448}\u{306e}\u{42b}\u{3084}\u{ac08}\u{3b1}\u{3c5}\u{3051}\u{362}\u{167}\u{5b2}\u{5d6}\u{e6}\u{3089}\u{14c}\u{3088}\u{ac04}\u{5d4}\u{3047}\u{307a}\u{398}\u{412}\u{ac13}\u{168}P"),
        ("\u{ac13}\u{638}\u{30b}\u{43d}\u{137}\u{397}{\u{11e}\u{306a}\u{152}\u{171}\u{169}\u{319}\u{c4}\u{34f}\u{fa}\u{136}\u{112}\u{4e1f}\u{4e06}\u{5bb}\u{435}j\u{914}\u{3042}\u{41f}\u{c7}?", "\u{1100}\u{1161}\u{11ba}\u{638}\u{43d}k\u{3b7}g\u{306a}\u{153}uuauke\u{4e1f}\u{4e06}\u{435}j\u{914}\u{3042}\u{43f}c", "47df78fa", "\u{ac13}\u{638}\u{30b}\u{43d}\u{137}\u{397}{\u{11e}\u{306a}\u{152}\u{171}\u{169}\u{319}\u{c4}\u{34f}\u{fa}\u{136}\u{112}\u{4e1f}\u{4e06}\u{5bb}\u{435}j\u{914}\u{3042}\u{41f}\u{c7}?"),
        ("\u{131}\u{342}\u{f3}\u{36a}\u{3075}\u{3b1}\u{644}\u{ee}\u{3051}\u{13a}\u{446}\u{3075}\u{334}\u{165}\u{42e}\u{30f}\u{3076}\u{5d1}j\u{914}\u{4e1b}\u{c9}\u{4e08}\u{94a}\u{646}\u{327}\u{3080}\u{307f}\u{660}4\u{42a}\u{5d4}\u{4e0f}\u{628}\u{317}\u{3071}\u{178}S\u{362}\u{355}\u{354}\u{158}\u{91f}O?\u{916}\u{eb}\u{d0}\u{631}z\u{f8}\u{911}I\u{41e}\u{3bb}\u{12f}\u{4e1a}\u{3095}", "\u{131}o\u{3075}\u{3b1}\u{644}i\u{3051}l\u{446}\u{3075}t\u{44e}\u{3075}\u{5d1}j\u{914}\u{4e1b}e\u{4e08}\u{94a}\u{646}\u{3080}\u{307f}\u{660}4\u{44a}\u{5d4}\u{4e0f}\u{628}\u{306f}ysr\u{91f}o\u{916}e\u{f0}\u{631}z\u{f8}\u{911}i\u{43e}\u{3bb}i\u{4e1a}\u{3095}", "5c091047", "\u{131}\u{342}\u{f3}\u{36a}\u{3075}\u{3b1}\u{644}\u{ee}\u{3051}\u{13a}\u{446}\u{3075}\u{334}\u{165}\u{42e}\u{30f}\u{3076}\u{5d1}j\u{914}\u{4e1b}\u{c9}\u{4e08}\u{94a}\u{646}\u{327}\u{3080}\u{307f}\u{660}4\u{42a}\u{5d4}\u{4e0f}\u{628}\u{317}\u{3071}\u{178}S\u{362}\u{355}"),
    ]

    func testPlaceKeyMatchesTheReaderScriptOnHostileText() {
        var fails = 0
        for v in Self.readerVectors {
            let n = PlaceKey.normalise(v.text), k = PlaceKey.key(v.text)
            if n != v.normalised || k != v.key {
                if fails == 0 { print("DEEP place key of \(v.text.debugDescription): Swift \(n.debugDescription) \(k), reader.js \(v.normalised.debugDescription) \(v.key)") }
                fails += 1
            }
        }
        XCTAssertEqual(fails, 0, "keys that differ from reader.js")
    }

    /// The quote: whitespace runs made one space, trimmed, the first 40 characters, as reader.js does.
    func testPlaceQuoteMatchesTheReaderScriptOnHostileText() {
        var bad: [(String, String, String)] = []
        for v in Self.readerVectors {
            guard let want = v.quote else { continue }
            let q = PlaceKey.quote(v.text)
            if q != want { bad.append((v.text, q, want)) }
        }
        if let first = bad.min(by: { $0.0.unicodeScalars.count < $1.0.unicodeScalars.count }) {
            print("DEEP place quote of \(first.0.debugDescription): Swift \(first.1.debugDescription), reader.js \(first.2.debugDescription) (\(bad.count) texts differ)")
        }
        XCTAssertTrue(bad.isEmpty, "\(bad.count) quotes differ from reader.js")
    }
}
