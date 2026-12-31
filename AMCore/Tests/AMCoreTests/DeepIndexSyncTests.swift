import Foundation
import XCTest
@testable import AMCore

/// Index files the website could serve: good versions, and files that must be refused.
enum DSSBodies {
    static let good: [Data] = (0..<6).map { k in
        Fixture.appJSON { top in
            Fixture.piece(&top, "2b") { $0["title"] = "Version \(k) \u{05E9}\u{1F600}" }
            if k % 2 == 1 {
                var pieces = top["pieces"] as! [[String: Any]]
                pieces.removeLast()
                top["pieces"] = pieces
            }
            if k == 4 { Fixture.piece(&top, "3") { $0["status"] = "withdrawn" } }
        }
    }

    static let candidatesForBad: [Data] = [
        Data(), Data("{}".utf8), Data("<html>502 Bad Gateway</html>".utf8), Data("null".utf8),
        good[0].prefix(good[0].count / 2), good[1].prefix(1), good[2].dropLast(1),
        Fixture.appJSON { $0["schema"] = 2 },
        Fixture.appJSON { $0["schema"] = 1e300 },
        Fixture.appJSON { $0["site"] = "https://evil.example" },
        Fixture.appJSON { $0["pieces"] = [[String: Any]]() },
        Fixture.appJSON { top in
            var pieces = top["pieces"] as! [[String: Any]]
            pieces.append(pieces[0])
            top["pieces"] = pieces
        },
    ]

    /// Only the candidates the decoder really refuses.
    static let bad: [Data] = candidatesForBad.filter { (try? IndexDecoder.decode($0)) == nil }

    /// good[0] with only its build time changed.
    static let regenerated: Data = Fixture.appJSON { top in
        Fixture.piece(&top, "2b") { $0["title"] = "Version 0 \u{05E9}\u{1F600}" }
        top["generated"] = "2099-01-01T00:00:00Z"
    }
}

final class DeepIndexSyncTests: XCTestCase {
    let address = IndexSync.address

    func diskIndex(_ folder: URL) -> Data? { try? Data(contentsOf: folder.appendingPathComponent("index.json")) }

    /// Random sequences of answers (good indexes, the same index again, damaged ones, 304, 500, no connection),
    /// starting with or without the bundled starter. After every step: the file on the device is the last good one
    /// served (a refused file is never kept), the index in memory is that file decoded, the outcome says what
    /// happened, the ETag is sent only for a copy on the device, the list is still to come only when the site did not answer, and a restart
    /// reads the same index.
    func testRandomAnswerSequencesKeepTheLastGoodIndex() async throws {
        XCTAssertGreaterThanOrEqual(DSSBodies.bad.count, 8, "the refused examples")
        var smallest = DSSSmallest()
        for seq in 0..<40 {
            var r = DSSRandom(seed: UInt64(9_000 + seq))
            let folder = tempDir()
            let net = DSSNet()
            let sync = IndexSync(client: net, folder: folder)
            let useStarter = r.chance(0.5)
            await sync.loadStored(starter: useStarter ? Fixture.appJSON : nil)
            var disk: Data? = nil
            var current: ContentIndex? = useStarter ? Fixture.index : nil
            var fromStarter = useStarter
            var etag: String? = nil
            var t = Date(timeIntervalSince1970: 1_800_000_000)
            var trace: [String] = []
            var toCome = false
            for step in 0..<10 {
                t = t.addingTimeInterval(Double(r.int(in: 601...5_000)))
                let force = r.chance(0.3)
                let header = (etag != nil && !fromStarter && current != nil) ? etag : nil
                let roll = r.int(100)
                var problem: String?
                switch roll {
                case 0..<45:
                    let same = disk != nil && r.chance(0.25)
                    let body = same ? disk! : r.pick(DSSBodies.good)
                    let tag: String? = r.chance(0.6) ? "\"e\(seq)-\(step)\"" : nil
                    await net.on(address, dssOK(body, etag: tag))
                    let out = await sync.refresh(now: t, force: force)
                    trace.append("good\(same ? "(same)" : "") -> \(out)")
                    switch out {
                    case .updated, .unchanged: break
                    default: problem = "a good index gave \(out)"
                    }
                    if body == disk && !fromStarter && out != .unchanged { problem = "the same bytes again gave \(out)" }
                    disk = body; current = try IndexDecoder.decode(body); fromStarter = false; etag = tag
                case 45..<53:
                    // A hotel's Wi-Fi answers every address with its sign-in page, until the reader has signed in.
                    await net.on(address, .success(HTTPResponse(status: 200, headers: ["Content-Type": "text/html; charset=utf-8", "ETag": "\"in\""],
                                                                body: Data("<!DOCTYPE html><title>Sign in</title>".utf8))))
                    let out = await sync.refresh(now: t, force: force)
                    trace.append("sign-in page -> \(out)")
                    if case .rejected = out {} else { problem = "a sign-in page gave \(out)" }
                case 53..<70:
                    let body = r.pick(DSSBodies.bad)
                    await net.on(address, dssOK(body, etag: "\"bad\""))
                    let out = await sync.refresh(now: t, force: force)
                    trace.append("bad(\(body.count) bytes) -> \(out)")
                    if case .rejected = out {} else { problem = "a damaged index (\(body.count) bytes) gave \(out)" }
                case 70..<80:
                    await net.on(address, dssStatus(304))
                    let out = await sync.refresh(now: t, force: force)
                    trace.append("304 -> \(out)")
                    if out != .unchanged { problem = "304 gave \(out)" }
                case 80..<90:
                    await net.on(address, dssStatus(500))
                    let out = await sync.refresh(now: t, force: force)
                    trace.append("500 -> \(out)")
                    if out != .failed(.status(500)) { problem = "500 gave \(out)" }
                default:
                    await net.on(address, .failure(.offline))
                    let out = await sync.refresh(now: t, force: force)
                    trace.append("offline -> \(out)")
                    if out != .failed(.offline) { problem = "offline gave \(out)" }
                }
                let asked = await net.count()
                if asked != step + 1 { problem = problem ?? "asked \(asked) times after \(step + 1) refreshes" }
                // Asked on for (SiteWatch) only while the site has not answered: after a broken list too it would be asked for as long as the app is open.
                // A sign-in page changes nothing: a list that was to come still is.
                if !(45..<53).contains(roll) { toCome = roll >= 90 }
                let owed = await sync.owed
                if owed != toCome { problem = problem ?? "the list counts as still to come: \(owed)" }
                let last = await net.last()
                if last?.headers["If-None-Match"] != header {
                    problem = problem ?? "sent If-None-Match \(String(describing: last?.headers["If-None-Match"])), want \(String(describing: header))"
                }
                if last?.headers["Accept"] != "application/json" { problem = problem ?? "no Accept header" }
                if diskIndex(folder) != disk { problem = problem ?? "the file on the device is not the last good index" }
                let now = await sync.current
                if now != current { problem = problem ?? "the index in memory is not the last good index" }
                if let problem {
                    smallest.note(step, "sequence \(seq), starter \(useStarter): \(trace.joined(separator: ", ")): \(problem)")
                    XCTFail("sequence \(seq) step \(step): \(problem)")
                    break
                }
            }
            let again = IndexSync(client: net, folder: folder)
            let loaded = await again.loadStored(starter: Fixture.appJSON)
            XCTAssertEqual(loaded, current ?? Fixture.index, "sequence \(seq): a restart reads another index")
        }
        smallest.report("IndexSync sequences")
    }

    /// The index is asked at most every 10 minutes: 599.999 s after the last ask nothing is sent, at 600 s it is; a
    /// clock set back does not lock the app out; the gate survives a restart; a damaged state file does not lock it.
    func testTheTenMinuteGateAtItsEdges() async throws {
        let folder = tempDir()
        let net = DSSNet()
        await net.on(address, dssOK(DSSBodies.good[0], etag: "\"a\""))
        let sync = IndexSync(client: net, folder: folder)
        await sync.loadStored(starter: nil)
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        let first = await sync.refresh(now: t0)
        guard case .updated = first else { return XCTFail("\(first)") }
        let early = await sync.refresh(now: t0.addingTimeInterval(599.999))
        XCTAssertEqual(early, .skipped)
        let forced = await sync.refresh(now: t0.addingTimeInterval(1), force: true)
        XCTAssertNotEqual(forced, .skipped, "a forced refresh is never skipped")
        let t1 = t0.addingTimeInterval(1)
        let onTime = await sync.refresh(now: t1.addingTimeInterval(600))
        XCTAssertNotEqual(onTime, .skipped, "600 s after the last ask")
        let t2 = t1.addingTimeInterval(600)
        let back = await sync.refresh(now: t2.addingTimeInterval(-3_600))
        XCTAssertNotEqual(back, .skipped, "a clock set back an hour")
        let t3 = t2.addingTimeInterval(-3_600)
        // A restart remembers the last ask.
        let restarted = IndexSync(client: net, folder: folder)
        await restarted.loadStored(starter: nil)
        let soon = await restarted.refresh(now: t3.addingTimeInterval(60))
        XCTAssertEqual(soon, .skipped, "the gate is forgotten on restart")
        // A damaged state file never locks the app out.
        for junk in ["", "garbage", "{\"lastAttempt\":\"tomorrow\"}", "[]", "{\"etag\":5}"] {
            try Data(junk.utf8).write(to: folder.appendingPathComponent("index-meta.json"))
            let fresh = IndexSync(client: net, folder: folder)
            await fresh.loadStored(starter: nil)
            let out = await fresh.refresh(now: t3.addingTimeInterval(60))
            XCTAssertNotEqual(out, .skipped, junk)
            if case .failed = out { XCTFail("\(junk): \(out)") }
        }
        let asked = await net.count()
        XCTAssertEqual(asked, 4 + 5)
    }

    /// The ETag goes only with a copy on the device: none for the starter, none once the kept copy is damaged and the
    /// starter stands in; a 200 without an ETag forgets the old one; the same bytes again keep the new ETag.
    func testTheETagFollowsTheCopyOnTheDevice() async throws {
        let folder = tempDir()
        let net = DSSNet()
        let sync = IndexSync(client: net, folder: folder)
        await sync.loadStored(starter: Fixture.appJSON)
        await net.on(address, dssOK(DSSBodies.good[0], etag: "\"one\""))
        _ = await sync.refresh(force: true)
        var last = await net.last()
        XCTAssertNil(last?.headers["If-None-Match"], "no ETag for the starter")
        await net.on(address, dssOK(DSSBodies.good[0], etag: "\"one-again\""))
        let same = await sync.refresh(force: true)
        XCTAssertEqual(same, .unchanged)
        last = await net.last()
        XCTAssertEqual(last?.headers["If-None-Match"], "\"one\"")
        await net.on(address, dssStatus(304))
        _ = await sync.refresh(force: true)
        last = await net.last()
        XCTAssertEqual(last?.headers["If-None-Match"], "\"one-again\"", "the same bytes keep the newer ETag")
        await net.on(address, dssOK(DSSBodies.good[1]))
        _ = await sync.refresh(force: true)
        await net.on(address, dssStatus(304))
        _ = await sync.refresh(force: true)
        last = await net.last()
        XCTAssertNil(last?.headers["If-None-Match"], "an index served without an ETag forgets the old one")
        // The kept copy is damaged: the starter stands in and no ETag is sent for a copy that is gone.
        await net.on(address, dssOK(DSSBodies.good[2], etag: "\"two\""))
        _ = await sync.refresh(force: true)
        try Data("{\"schema\":1,\"pie".utf8).write(to: folder.appendingPathComponent("index.json"))
        let after = IndexSync(client: net, folder: folder)
        let loaded = await after.loadStored(starter: Fixture.appJSON)
        XCTAssertEqual(loaded, Fixture.index)
        let starter = await after.fromStarter
        XCTAssertTrue(starter)
        await net.on(address, dssStatus(304))
        _ = await after.refresh(force: true)
        last = await net.last()
        XCTAssertNil(last?.headers["If-None-Match"], "an ETag was sent for a copy that is no longer on the device")
        // A good index then replaces the damaged file.
        await net.on(address, dssOK(DSSBodies.good[3]))
        let fixed = await after.refresh(force: true)
        if case .updated = fixed {} else { XCTFail("\(fixed)") }
        XCTAssertEqual(diskIndex(folder), DSSBodies.good[3])
    }

    /// A new build time alone is no news: nothing to redraw, but the newer file is kept.
    func testOnlyTheBuildTimeChanged() async throws {
        let folder = tempDir()
        let net = DSSNet()
        let sync = IndexSync(client: net, folder: folder)
        await net.on(address, dssOK(DSSBodies.good[0]))
        let first = await sync.refresh(force: true)
        if case .updated = first {} else { XCTFail("\(first)") }
        await net.on(address, dssOK(DSSBodies.regenerated, etag: "\"r\""))
        let second = await sync.refresh(force: true)
        XCTAssertEqual(second, .unchanged)
        XCTAssertEqual(diskIndex(folder), DSSBodies.regenerated)
        let g = await sync.current?.generated
        XCTAssertEqual(g, "2099-01-01T00:00:00Z")
    }

    /// Where the index cannot be written (a file in the way of the folder), refresh says so and changes nothing in
    /// memory; it never pretends to have a new index.
    func testAnUnwritableFolderNeverPretends() async throws {
        let folder = tempDir().appendingPathComponent("blocked")
        try Data("file".utf8).write(to: folder)
        let net = DSSNet()
        let sync = IndexSync(client: net, folder: folder)
        await sync.loadStored(starter: Fixture.appJSON)
        await net.on(address, dssOK(DSSBodies.good[1]))
        let out = await sync.refresh(force: true)
        XCTAssertEqual(out, .failed(.other("could not keep the index")))
        let current = await sync.current
        XCTAssertEqual(current, Fixture.index)
        let none = IndexSync(client: net, folder: folder)
        let nothing = await none.loadStored(starter: nil)
        XCTAssertNil(nothing)
        XCTAssertEqual(LaunchState.resolve(hasIndex: nothing != nil, online: true, loading: false), .firstVisitNeedsConnection)
    }
}

final class DeepIndexDiffTests: XCTestCase {
    static func mutate(_ base: ContentIndex, _ r: inout DSSRandom) -> ContentIndex {
        var i = base
        var pieces = i.pieces
        for _ in 0..<r.int(4) where !pieces.isEmpty { pieces.remove(at: r.int(pieces.count)) }
        for k in pieces.indices where r.chance(0.15) {
            pieces[k].status = r.pick([PieceStatus.live, .held, .withdrawn, .unknown("x")])
        }
        for k in pieces.indices where r.chance(0.15) { pieces[k].title += " (revised)" }
        for k in pieces.indices where r.chance(0.1) { pieces[k].hash = r.hex64() }
        for n in 0..<r.int(3) {
            var p = base.pieces[r.int(base.pieces.count)]
            p.id = "new\(n)"
            p.url = URL(string: "https://artificial-minds.org/new\(n)/new\(n).html")!
            p.status = r.chance(0.8) ? .live : .withdrawn
            if pieces.contains(where: { $0.id == p.id }) { continue }
            pieces.insert(p, at: r.int(pieces.count + 1))
        }
        i.pieces = pieces
        var pictures = i.pictures
        for _ in 0..<r.int(3) where !pictures.isEmpty { pictures.remove(at: r.int(pictures.count)) }
        for n in 0..<r.int(3) where !base.pictures.isEmpty {
            var p = base.pictures[r.int(base.pictures.count)]
            p.id = "newpic\(n)"
            if pictures.contains(where: { $0.id == p.id }) { continue }
            pictures.insert(p, at: r.int(pictures.count + 1))
        }
        i.pictures = pictures
        if r.chance(0.2) { i.rotation = Rotation(start: PieceDate(year: 2026), ids: pictures.prefix(3).map(\.id)) }
        return i
    }

    /// Over generated pairs of indexes: added, changed and removed are exactly the shown pieces that came, changed or
    /// went, in the website's order; the diff backwards swaps added and removed; an index against itself is no news.
    func testDiffPropertiesOverMutatedIndexes() {
        let base = Fixture.index
        var smallest = DSSSmallest()
        for seed in 0..<300 {
            var r = DSSRandom(seed: UInt64(seed))
            let a = Self.mutate(base, &r), b = r.chance(0.3) ? Self.mutate(a, &r) : Self.mutate(base, &r)
            let d = IndexDiff(old: a, new: b), back = IndexDiff(old: b, new: a)
            func shown(_ i: ContentIndex) -> [String: Piece] {
                Dictionary(i.pieces.filter { $0.status.isShown }.map { ($0.id, $0) }, uniquingKeysWith: { x, _ in x })
            }
            let sa = shown(a), sb = shown(b)
            var bad: [String] = []
            if d.added != b.pieces.map(\.id).filter({ sb[$0] != nil && sa[$0] == nil }) { bad.append("added \(d.added)") }
            if d.removed != a.pieces.map(\.id).filter({ sa[$0] != nil && sb[$0] == nil }) { bad.append("removed \(d.removed)") }
            if Set(d.changed) != Set(sb.keys.filter { sa[$0] != nil && sa[$0] != sb[$0] }) { bad.append("changed \(d.changed)") }
            if !Set(d.added).isDisjoint(with: d.removed) || !Set(d.added).isDisjoint(with: d.changed) || !Set(d.removed).isDisjoint(with: d.changed) {
                bad.append("a piece in two lists")
            }
            if back.added != d.removed || back.removed != d.added || Set(back.changed) != Set(d.changed) { bad.append("not symmetric") }
            if back.picturesAdded != d.picturesRemoved || back.picturesRemoved != d.picturesAdded { bad.append("pictures not symmetric") }
            let picsDiffer = Set(a.pictures.map(\.id)) != Set(b.pictures.map(\.id))
            if d.rotationChanged != (a.rotation != b.rotation || picsDiffer) { bad.append("rotationChanged \(d.rotationChanged)") }
            if d.isEmpty != (d.added.isEmpty && d.changed.isEmpty && d.removed.isEmpty && d.picturesAdded.isEmpty && d.picturesRemoved.isEmpty && !d.rotationChanged && !d.otherChanged) {
                bad.append("isEmpty")
            }
            if !IndexDiff(old: a, new: a).isEmpty { bad.append("an index against itself is news") }
            let fresh = IndexDiff(old: nil, new: b)
            if fresh.added != b.pieces.filter({ $0.status.isShown }).map(\.id) || !fresh.removed.isEmpty || !fresh.changed.isEmpty {
                bad.append("first index")
            }
            if !bad.isEmpty { smallest.note(a.pieces.count + b.pieces.count, "seed \(seed): \(bad.joined(separator: "; "))") }
            XCTAssertEqual(bad, [], "seed \(seed)")
        }
        smallest.report("IndexDiff")
    }

    /// After an update of the app: its own list is the newer one, or the kept one is.
    func testTheNewerOfTheKeptAndTheCarriedListIsTaken() async throws {
        func list(_ made: String?, _ title: String) -> Data {
            Fixture.appJSON { top in
                top["generated"] = made
                Fixture.piece(&top, "2b") { $0["title"] = title }
            }
        }
        func title(kept: String?, carried: String?) async -> String? {
            let folder = tempDir()
            try? list(kept, "kept").write(to: folder.appendingPathComponent("index.json"))
            let i = await IndexSync(client: DSSNet(), folder: folder).loadStored(starter: list(carried, "carried"))
            return i?.pieces.first { $0.id == "2b" }?.title
        }
        let day = "2026-12-09T07:34:26Z", later = "2026-12-29T09:00:00Z"
        var taken = await title(kept: day, carried: later)
        XCTAssertEqual(taken, "carried", "the app's own list is newer")
        taken = await title(kept: later, carried: day)
        XCTAssertEqual(taken, "kept", "the site's list is newer")
        taken = await title(kept: day, carried: day)
        XCTAssertEqual(taken, "kept", "as old as each other")
        taken = await title(kept: nil, carried: later)
        XCTAssertEqual(taken, "kept", "a list that does not say when it was made")
    }

    /// The website's list replaces the one in use, whether the app carried that one or got it from the site before, unless it was made earlier: then
    /// nothing changes on the screen or on the device, now and after a restart.
    func testAnOlderListOfTheSiteReplacesNothing() async throws {
        func list(_ made: String?, _ title: String) -> Data {
            Fixture.appJSON { top in
                top["generated"] = made
                Fixture.piece(&top, "2b") { $0["title"] = title }
            }
        }
        let day = "2026-12-31T13:51:46Z", earlier = "2026-12-31T13:51:45Z", later = "2027-01-10T11:00:00Z", ahead = "2027-01-10T12:59:00Z", farOff = "2027-01-10T13:01:00Z"
        // The site says that it is noon on 10 January, once in an answer that was kept on the way for three hours. The phone's clock is right, a year
        // behind or a year ahead, and only counts when the site says nothing.
        func phone(_ year: Int) -> Date { ISO8601DateFormatter().date(from: "\(year)-01-10T12:00:00Z")! }
        let noon = ["Date": "Sun, 10 Jan 2027 12:00:00 GMT"], clocks: [(site: [String: String], phone: Date)] = [
            (noon, phone(2027)), (noon, phone(2026)), (noon, phone(2028)), ([:], phone(2027)),
            (["Date": "Sun, 10 Jan 2027 09:00:00 GMT", "Age": "10800"], phone(2026))]
        for (used, came, taken, why) in [(day, later, true, "a later list"), (day, earlier, false, "a list that is a second older"),
                                         (day, day, true, "another list of the same moment"), (day, nil, true, "a list that names no moment"),
                                         (day, "2026-12-31T13:51:45.500Z", true, "a moment in another form is none"),
                                         (ahead, day, false, "a list in use that is less than an hour ahead"),
                                         (farOff, day, true, "a list in use from a wrong clock keeps nothing out")] as [(String, String?, Bool, String)] {
            for carried in [true, false] { for clock in clocks {
                func answer(_ body: Data, _ tag: String) -> Result<HTTPResponse, NetError> {
                    .success(HTTPResponse(status: 200, headers: ["ETag": tag].merging(clock.site) { a, _ in a }, body: body))
                }
                let folder = tempDir(), net = DSSNet(), sync = IndexSync(client: net, folder: folder), mine = list(used, "in use"), its = list(came, "from the site")
                if carried {
                    await sync.loadStored(starter: mine)
                } else {
                    await net.on(IndexSync.address, answer(mine, "\"mine\""))
                    _ = await sync.refresh(now: clock.phone, force: true)
                }
                await net.on(IndexSync.address, answer(its, "\"its\""))
                let said = await sync.refresh(now: clock.phone, force: true), what = "\(why), \(carried ? "over the app's own" : "over the site's"), site \(clock.site), phone \(clock.phone)"
                if case .updated = said { XCTAssertTrue(taken, what) } else { XCTAssertFalse(taken, "\(what): \(said)") }
                func title(_ s: IndexSync) async -> String? { await s.current?.pieces.first { $0.id == "2b" }?.title }
                let shown = await title(sync), again = IndexSync(client: DSSNet(), folder: folder)
                XCTAssertEqual(shown, taken ? "from the site" : "in use", what)
                await again.loadStored(starter: carried ? mine : nil)
                let after = await title(again)
                if !(carried && used == farOff) { XCTAssertEqual(after, shown, "\(what), after a restart") }
                let kept = try? Data(contentsOf: folder.appendingPathComponent("index.json"))
                XCTAssertEqual(kept, taken ? its : carried ? nil : mine, "\(what), on the device")
                let tag = await sync.meta.etag
                XCTAssertEqual(tag, taken ? "\"its\"" : carried ? nil : "\"mine\"", "\(what), its ETag")
            } }
        }
    }
}
