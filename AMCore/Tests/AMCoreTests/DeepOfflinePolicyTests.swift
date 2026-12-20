import Foundation
import XCTest
@testable import AMCore
import struct AMCore.Picture

/// A generated index, ledger and store, for the offline rules.
struct DSSWorld {
    var index: ContentIndex
    var ledger: Ledger
    var stored: Set<String>
    var size: Int { index.pieces.count + index.pictures.count + ledger.opened.count + ledger.files.count }

    static func make(seed: UInt64) -> DSSWorld {
        var r = DSSRandom(seed: seed)
        let site = "https://artificial-minds.org/"
        var pieces: [Piece] = []
        var candidates: [(URL, String?)] = []   // addresses the ledger may know, with the index's hash
        for i in 0..<r.int(in: 0...24) {
            let base = site + "p\(i)/"
            let kind = r.pick([PieceKind.essay, .essay, .essay, .experiment, .experiment, .gallery, .unknown("story")])
            let status = r.pick([PieceStatus.live, .live, .live, .live, .held, .withdrawn, .withdrawn, .unknown("draft")])
            var p = Piece(id: "id\(i)", kind: kind, url: URL(string: base + "page.html")!, title: "T\(i)", status: status)
            if r.chance(0.85) {
                let y = 2020 + r.int(6), m = 1 + r.int(12), d = 1 + r.int(28)
                p.date = PieceDate(year: y, month: m, day: d)
            }
            if r.chance(0.8) { p.hash = r.hex64() }
            if r.chance(0.9) {
                let any = r.int(2_000_000)
                p.bytes = r.pick([0, 1, 50_000, 1_500_000, 1_500_001, 3_000_000, any])
            }
            for k in 0..<r.int(4) {
                let h: String? = r.chance(0.6) ? r.hex64() : nil
                let b = r.int(500_000)
                p.files.append(FileRef(url: URL(string: base + "f\(k).webp")!, hash: h, bytes: b))
            }
            if r.chance(0.7) { p.card = ImageRef(url: URL(string: base + "card.webp")!) }
            if r.chance(0.4) { p.image = ImageRef(url: URL(string: base + "share.webp")!) }
            if r.chance(0.1) {
                let h: String? = r.chance(0.5) ? r.hex64() : nil
                p.companion = Piece.Companion(url: URL(string: base + "companion.html")!, title: nil, hash: h, bytes: nil)
            }
            if r.chance(0.5) {
                let h: String? = r.chance(0.7) ? r.hex64() : nil
                p.text = FileRef(url: URL(string: base + "text.txt")!, hash: h, bytes: 1_000)
            }
            candidates.append((p.url, p.hash))
            for f in p.files { candidates.append((f.url, f.hash)) }
            if let c = p.card { candidates.append((c.url, nil)) }
            if let t = p.text { candidates.append((t.url, t.hash)) }
            pieces.append(p)
        }
        var pictures: [Picture] = []
        for j in 0..<r.int(9) {
            let file = URL(string: site + "_img/pic\(j).webp")!
            var sizes: [Int: URL] = [:]
            if r.chance(0.7) { sizes = [600: URL(string: site + "_img/pic\(j)-600.webp")!, 1200: URL(string: site + "_img/pic\(j)-1200.webp")!] }
            let retired: PieceDate? = r.chance(0.2) ? PieceDate(year: 2025) : nil
            let pic = Picture(id: "pic\(j)", title: "P\(j)", file: file, width: 800, height: 600, sizes: sizes, retired: retired)
            pictures.append(pic)
            candidates.append((pic.file, nil)); candidates.append((pic.smallFile, nil))
        }
        let gallery: GalleryData? = r.chance(0.8)
            ? GalleryData(url: URL(string: site + "stillpoint/")!, data: URL(string: site + "stillpoint/data.js")!, hash: nil, bytes: nil) : nil
        let index = ContentIndex(site: SiteURL.root, pieces: pieces, gallery: gallery, pictures: pictures)

        var ledger = Ledger()
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        var openers = pieces.map(\.id).filter { _ in r.chance(0.4) }
        for g in 0..<r.int(3) { openers.append("ghost\(g)") }
        let slots = r.shuffled(Array(0..<max(openers.count, 1)))
        for (k, id) in openers.enumerated() {
            let any = r.int(30_000_000)
            let bytes = r.pick([0, 1_000, 5_000_000, 20_000_000, 25_000_000, 30_000_000, 49_999_999, 50_000_000, any])
            ledger.opened[id] = .init(at: t0.addingTimeInterval(Double(slots[k]) * 60), bytes: bytes)
        }
        for k in KeepSet.allCases where r.chance(0.5) { ledger.keep.insert(k) }
        for (u, h) in candidates where r.chance(0.3) {
            let mine = r.chance(0.5)
            let fresh = r.hex64()
            ledger.files[SiteURL.key(u)] = (mine ? h : nil) ?? fresh
        }
        let shared = URL(string: site + "shared/s.css")!
        for p in pieces where r.chance(0.3) {
            var list = (0..<r.int(3)).map { URL(string: p.url.deletingLastPathComponent().absoluteString + "asset\($0).webp")! }
            if r.chance(0.5) { list.append(shared) }
            ledger.assets[SiteURL.key(p.url)] = list
        }
        ledger.assets[SiteURL.key(shared)] = [URL(string: site + "shared/font.woff2")!]

        var hashes = Set<String>()
        for p in pieces {
            if let h = p.hash { hashes.insert(h) }
            for f in p.files { if let h = f.hash { hashes.insert(h) } }
            if let h = p.companion?.hash { hashes.insert(h) }
            if let h = p.text?.hash { hashes.insert(h) }
        }
        hashes.formUnion(ledger.files.values)
        var stored = Set(hashes.sorted().filter { _ in r.chance(0.5) })
        for _ in 0..<r.int(4) { stored.insert(r.hex64()) }
        return DSSWorld(index: index, ledger: ledger, stored: stored)
    }
}

final class DeepOfflinePolicyTests: XCTestCase {
    static let extra = [URL(string: "https://artificial-minds.org/search-index.json")!,
                        URL(string: "https://artificial-minds.org/p0/card.webp")!]

    /// Over 400 generated indexes, ledgers and stores, the plan never deletes what it keeps, fetches only what it keeps
    /// and lacks, keeps every file the table says is always kept, never keeps a withdrawn or held page, and gives the
    /// same plan for the same inputs whatever their history.
    func testPlanInvariantsOverGeneratedWorlds() {
        var smallest = DSSSmallest()
        for seed in 0..<400 {
            let w = DSSWorld.make(seed: UInt64(seed))
            var bad: [String] = []
            let plan = OfflinePolicy.plan(index: w.index, ledger: w.ledger, stored: w.stored, alwaysExtra: Self.extra)
            let key = { (u: URL) in SiteURL.key(u) }
            let retained = Set(plan.retain.map { key($0.url) })
            if retained.count != plan.retain.count { bad.append("an address retained twice") }
            if !plan.drop.isSubset(of: w.stored) { bad.append("drop names hashes the store lacks") }
            for x in plan.retain {
                if let h = x.hash, plan.drop.contains(h) { bad.append("drops the index's copy of retained \(x.url)") }
                if let h = w.ledger.files[key(x.url)], plan.drop.contains(h) { bad.append("drops the kept copy of retained \(x.url)") }
            }
            for x in plan.prefetch {
                if !retained.contains(key(x.url)) { bad.append("fetches \(x.url), which it does not keep") }
                if x.reason == .opened { bad.append("fetches the opened \(x.url) ahead") }
                let have = x.hash.map { w.stored.contains($0) } ?? w.ledger.files[key(x.url)].map { w.stored.contains($0) } ?? false
                if have { bad.append("fetches \(x.url), which is already stored") }
            }
            let fetched = Set(plan.prefetch.map { key($0.url) })
            for x in plan.retain where x.reason != .opened {
                let have = x.hash.map { w.stored.contains($0) } ?? w.ledger.files[key(x.url)].map { w.stored.contains($0) } ?? false
                if !have && !fetched.contains(key(x.url)) { bad.append("keeps \(x.url) (\(x.reason)) but never fetches it") }
            }
            let shown = w.index.pieces.filter { $0.status.isShown }
            for p in shown {
                if let c = p.card, !retained.contains(key(c.url)) { bad.append("drops the card of \(p.id)") }
                if let t = p.text, !retained.contains(key(t.url)) { bad.append("drops the search text of \(p.id)") }
            }
            for u in Self.extra where !retained.contains(key(u)) { bad.append("drops the always-kept \(u)") }
            for pic in w.index.pictures {
                let has = retained.contains(key(pic.smallFile))
                if pic.retired == nil && !has { bad.append("drops the small copy of \(pic.id)") }
            }
            if let d = w.index.gallery?.data, !retained.contains(key(d)) { bad.append("drops the gallery's data") }
            for p in OfflinePolicy.newest(w.index) where !retained.contains(key(p.url)) { bad.append("drops the newest \(p.id)") }
            if w.ledger.keep.contains(.essaysAndExperiments) {
                for p in shown where (p.kind == .essay || p.kind == .experiment) && !retained.contains(key(p.url)) {
                    bad.append("drops kept \(p.id)")
                }
            }
            if w.ledger.keep.contains(.galleryPictures) {
                for pic in w.index.pictures where pic.retired == nil && !retained.contains(key(pic.file)) { bad.append("drops kept picture \(pic.id)") }
            }
            for p in w.index.pieces where !p.status.isShown {
                if retained.contains(key(p.url)) { bad.append("keeps the \(p.status) page \(p.id)") }
                if let h = p.hash, w.stored.contains(h), !plan.drop.contains(h) { bad.append("does not delete the \(p.status) page \(p.id)") }
            }
            // With no connection or in Low Data Mode nothing is fetched, and the rest of the plan is the same.
            for (low, online) in [(true, true), (false, false), (true, false)] {
                let q = OfflinePolicy.plan(index: w.index, ledger: w.ledger, stored: w.stored, alwaysExtra: Self.extra, lowData: low, online: online)
                if !q.prefetch.isEmpty { bad.append("fetches with lowData \(low), online \(online)") }
                if q.retain != plan.retain || q.drop != plan.drop || q.forget != plan.forget { bad.append("lowData \(low) online \(online) changes the plan") }
            }
            // The same ledger, built in another order and size: the same plan.
            var other = Ledger()
            var opened = [String: Ledger.Opened](minimumCapacity: 512), files = [String: String](minimumCapacity: 512)
            var assets = [String: [URL]](minimumCapacity: 512)
            for (k, v) in w.ledger.opened.sorted(by: { $0.key > $1.key }) { opened[k] = v }
            for (k, v) in w.ledger.files.sorted(by: { $0.key > $1.key }) { files[k] = v }
            for (k, v) in w.ledger.assets.sorted(by: { $0.key > $1.key }) { assets[k] = v }
            other.opened = opened; other.files = files; other.assets = assets; other.keep = w.ledger.keep
            if OfflinePolicy.plan(index: w.index, ledger: other, stored: w.stored, alwaysExtra: Self.extra) != plan { bad.append("not deterministic") }
            if !bad.isEmpty { smallest.note(w.size, "seed \(seed): \(bad.prefix(3).joined(separator: "; "))") }
            XCTAssertEqual(bad, [], "seed \(seed)")
        }
        smallest.report("OfflinePolicy.plan")
    }

    /// The opened pages kept are the newest ones whose sizes add up to at most 50 MB; the first one that would go over
    /// and every older one are forgotten, and so is every opened piece that is withdrawn, held or gone from the index.
    func testOpenedPagesKeepTheNewestUpToTheCap() {
        var smallest = DSSSmallest()
        for seed in 1_000..<1_400 {
            let w = DSSWorld.make(seed: UInt64(seed))
            let plan = OfflinePolicy.plan(index: w.index, ledger: w.ledger, stored: w.stored)
            var bad: [String] = []
            let shownIDs = Set(w.index.pieces.filter { $0.status.isShown }.map(\.id))
            if !plan.forget.isSubset(of: Set(w.ledger.opened.keys)) { bad.append("forgets a piece never opened") }
            for id in w.ledger.opened.keys where !shownIDs.contains(id) && !plan.forget.contains(id) { bad.append("keeps the unshown \(id)") }
            let live = w.ledger.opened.filter { shownIDs.contains($0.key) }.sorted { $0.value.at > $1.value.at }
            let kept = live.filter { !plan.forget.contains($0.key) }
            let total = kept.reduce(0) { $0 + $1.value.bytes }
            if total > FetchPolicy.openedCap { bad.append("keeps \(total) bytes of opened pages") }
            if let firstGone = live.firstIndex(where: { plan.forget.contains($0.key) }) {
                if live[firstGone...].contains(where: { !plan.forget.contains($0.key) }) { bad.append("keeps an older page and forgets a newer one") }
                if total + live[firstGone].value.bytes <= FetchPolicy.openedCap { bad.append("forgets \(live[firstGone].key), which fits") }
            }
            let retained = Set(plan.retain.map { SiteURL.key($0.url) })
            for (id, _) in kept {
                if let p = w.index.pieces.first(where: { $0.id == id }), !retained.contains(SiteURL.key(p.url)) { bad.append("forgets the page of kept \(id)") }
            }
            if !bad.isEmpty { smallest.note(w.ledger.opened.count, "seed \(seed): \(bad.joined(separator: "; ")) in \(w.ledger.opened)") }
            XCTAssertEqual(bad, [], "seed \(seed)")
        }
        smallest.report("opened cap")
    }

    /// Exactly 50 MB of opened pages stays; one byte more forgets the oldest. Pages of no size never count; a single
    /// page larger than the cap never crashes the plan and never leaves more than 50 MB kept.
    func testOpenedCapAtItsEdges() {
        let i = Fixture.index
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        func forget(_ list: [(String, Int)]) -> Set<String> {
            var l = Ledger()
            for (k, (id, bytes)) in list.enumerated() { l.opened[id] = .init(at: t.addingTimeInterval(Double(-k)), bytes: bytes) }
            return OfflinePolicy.plan(index: i, ledger: l, stored: []).forget
        }
        XCTAssertEqual(forget([("4", 30_000_000), ("3", 20_000_000)]), [], "exactly at the cap")
        XCTAssertEqual(forget([("4", 30_000_000), ("3", 20_000_001)]), ["3"], "one byte over: the oldest goes")
        XCTAssertEqual(forget([("5", 50_000_000)]), [])
        XCTAssertEqual(forget([("5", 50_000_001)]), ["5"])
        XCTAssertEqual(forget(i.pieces.map { ($0.id, 0) }), [], "pages of no size")
        XCTAssertEqual(forget([("4", 1), ("3", 49_999_999), ("5", 0)]), [], "a page of no size after the cap is reached")
        let huge = forget([("4", 999_999_999_999_999), ("3", 1_000), ("5", 1_000)])
        XCTAssertTrue(huge.contains("4"), "a page over the cap by itself is not kept")
        XCTAssertEqual(forget([]), [])
    }

    /// A damaged index can give a page a negative size; the reader records it as the page's size when it opens it.
    /// That must not let the opened pages go over the 50 MB cap: what is kept is still at most 50 MB of real pages.
    func testANegativeSizeDoesNotLiftTheOpenedCap() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { top in Fixture.piece(&top, "5") { $0["bytes"] = -40_000_000 } })
        // The decoder now reads a negative size as missing, but a ledger saved by an older version can still hold one,
        // so the opened page's size is set to -40 MB directly below.
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        var l = Ledger()
        // As the app's markOpened does: the piece's bytes from the index.
        for (k, id) in ["4", "5", "6a", "7"].enumerated() {
            let bytes = id == "5" ? -40_000_000 : 30_000_000
            l.opened[id] = .init(at: t.addingTimeInterval(Double(-k * 60)), bytes: bytes)
        }
        let plan = OfflinePolicy.plan(index: i, ledger: l, stored: [])
        let kept = l.opened.filter { !plan.forget.contains($0.key) }
        let real = kept.reduce(0) { $0 + max(0, $1.value.bytes) }
        if real > FetchPolicy.openedCap { print("DEEP opened cap: a page of size -40000000 kept \(kept.keys.sorted()) = \(real) bytes over the 50 MB cap") }
        XCTAssertLessThanOrEqual(real, FetchPolicy.openedCap, "kept \(kept.keys.sorted()): \(real) bytes of opened pages")
    }

    /// The Settings size of "Essays and experiments" is never negative, whatever sizes a damaged index gives.
    func testKeepSizeIsNeverNegative() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { top in Fixture.piece(&top, "3") { $0["bytes"] = -999_999_999_999 } })
        let size = OfflinePolicy.size(of: .essaysAndExperiments, index: i)
        if let s = size, s < 0 { print("DEEP keep size: one page of -999999999999 bytes makes the Settings size \(s)") }
        XCTAssertGreaterThanOrEqual(size ?? 0, 0)
        XCTAssertNil(OfflinePolicy.size(of: .galleryPictures, index: i))
    }

    /// With "Keep for offline" on, every essay and experiment page the device lacks is fetched ahead, including one
    /// the reader opened earlier (say the site has since published a newer version, or a picture failed while
    /// reading). Opened pages are otherwise left to the reader, but here the reader asked to keep everything.
    func testKeepEverythingAlsoFetchesPagesOpenedEarlier() {
        let i = Fixture.index
        let p = i.pieces.first { $0.id == "3" }!
        XCTAssertFalse(OfflinePolicy.newest(i).contains { $0.id == "3" })
        var l = Ledger()
        l.keep = [.essaysAndExperiments]
        l.opened["3"] = .init(at: Date(timeIntervalSince1970: 1_800_000_000), bytes: p.bytes ?? 0)
        let old = String(repeating: "0", count: 64)
        l.files[SiteURL.key(p.url)] = old   // the copy read earlier; the index now names a newer one
        let plan = OfflinePolicy.plan(index: i, ledger: l, stored: [old])
        let fetched = plan.prefetch.contains { SiteURL.key($0.url) == SiteURL.key(p.url) }
        if !fetched { print("DEEP keep set: with Keep on, the opened essay 3 (newer copy missing) is never fetched ahead") }
        XCTAssertTrue(fetched, "Keep is on and the newer copy of essay 3 is missing, but it is not fetched ahead")
        // Without the earlier open it is fetched: the open is what hides it.
        l.opened = [:]
        XCTAssertTrue(OfflinePolicy.plan(index: i, ledger: l, stored: [old]).prefetch.contains { SiteURL.key($0.url) == SiteURL.key(p.url) })
    }

    /// The three newest essays: by date, live only, dated only, at most 1.5 MB (exactly 1.5 MB counts, one byte more
    /// does not), experiments never.
    func testNewestAtItsEdges() {
        func e(_ id: String, _ date: String?, bytes: Int?, kind: PieceKind = .essay, status: PieceStatus = .live) -> Piece {
            Piece(id: id, kind: kind, url: URL(string: "https://artificial-minds.org/\(id)/\(id).html")!, title: id,
                  date: date.flatMap { PieceDate($0) }, status: status, bytes: bytes)
        }
        let pieces = [e("big", "2026-04", bytes: 1_500_001), e("edge", "2026-03", bytes: 1_500_000), e("x", "2027-01", bytes: 10, kind: .experiment),
                      e("undated", nil, bytes: 10), e("nobytes", "2026-02", bytes: nil), e("gone", "2026-05", bytes: 10, status: .withdrawn),
                      e("held", "2026-06", bytes: 10, status: .held), e("odd", "2026-07", bytes: 10, status: .unknown("draft")),
                      e("older", "2025-12-31", bytes: 10), e("oldest", "2025", bytes: 10), e("neg", "2024", bytes: -5)]
        let i = ContentIndex(site: SiteURL.root, pieces: pieces)
        XCTAssertEqual(OfflinePolicy.newest(i).map(\.id), ["edge", "nobytes", "older"])
        XCTAssertEqual(OfflinePolicy.newest(ContentIndex(site: SiteURL.root, pieces: [])).map(\.id), [])
        XCTAssertEqual(OfflinePolicy.newest(ContentIndex(site: SiteURL.root, pieces: [e("one", "2020", bytes: 1)])).map(\.id), ["one"])
        // A later day in the same month comes first.
        let j = ContentIndex(site: SiteURL.root, pieces: [e("y", "2026", bytes: 1), e("m", "2026-01", bytes: 1), e("d", "2026-01-02", bytes: 1)])
        XCTAssertEqual(OfflinePolicy.newest(j).first?.id, "d")
        // Over generated worlds: at most three, each qualifies, in date order, and none left out is newer.
        for seed in 2_000..<2_300 {
            let w = DSSWorld.make(seed: UInt64(seed))
            let got = OfflinePolicy.newest(w.index)
            let ok = w.index.pieces.filter { $0.status.isShown && $0.kind == .essay && $0.date != nil && ($0.bytes ?? 0) <= FetchPolicy.largePage }
            XCTAssertEqual(got.count, min(3, ok.count), "seed \(seed)")
            XCTAssertTrue(got.allSatisfy { g in ok.contains { $0.id == g.id } }, "seed \(seed)")
            XCTAssertEqual(got.map { $0.date! }, got.map { $0.date! }.sorted(by: >), "seed \(seed)")
            if let last = got.last?.date {
                XCTAssertFalse(ok.contains { p in !got.contains { $0.id == p.id } && p.date! > last }, "seed \(seed): a newer essay left out")
            }
        }
    }

    /// The measured sizes file: positive whole numbers are read, anything else is left out, and a damaged file reads
    /// as nothing.
    func testMeasuredSizesFile() {
        XCTAssertEqual(OfflinePolicy.measuredSizes(Data("{\"essaysAndExperiments\": 29000000, \"galleryPictures\": 81000000}".utf8)),
                       [.essaysAndExperiments: 29_000_000, .galleryPictures: 81_000_000])
        XCTAssertEqual(OfflinePolicy.measuredSizes(Data("{\"essaysAndExperiments\": 0, \"galleryPictures\": -5}".utf8)), [:])
        XCTAssertEqual(OfflinePolicy.measuredSizes(Data("{\"essaysAndExperiments\": \"29 MB\", \"other\": 5}".utf8)), [:])
        for text in ["", "[]", "null", "{", "{\"galleryPictures\": 1e400}", "{\"galleryPictures\": null}"] {
            XCTAssertEqual(OfflinePolicy.measuredSizes(Data(text.utf8)), [:], text)
        }
        // A measured size stands in only when the index cannot tell (schema 1 lists no page files).
        let measured: [KeepSet: Int] = [.essaysAndExperiments: 29_000_000, .galleryPictures: 81_000_000]
        XCTAssertEqual(OfflinePolicy.size(of: .essaysAndExperiments, index: Fixture.index, measured: measured), 29_000_000)
        XCTAssertEqual(OfflinePolicy.size(of: .galleryPictures, index: Fixture.index, measured: measured), 81_000_000)
        XCTAssertEqual(OfflinePolicy.size(of: .galleryPictures, index: Fixture.index, measured: [:]), nil)
    }
}
