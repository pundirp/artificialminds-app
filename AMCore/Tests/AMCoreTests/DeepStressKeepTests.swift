import Foundation
import XCTest
@testable import AMCore

/// The keep loop against the reader (SAN-1). The app's keep pass (App/Shell/AppModel.swift `planKeeping`) plans from
/// the ledger and the store's file list, fetches, and at the end removes what the plan drops. It used to remove
/// `plan.drop` with `store.remove`, so a page the reader stored or opened after the plan was made was lost. These tests
/// replay the keep pass with `Fetcher.ledgerForKeeping` and `Fetcher.drop(_:plannedAt:)`, which leave alone what was
/// stored, served or opened after the plan.
final class DeepStressKeepTests: XCTestCase {
    static let essay = "5"   // a live essay that is not one of the three newest

    /// The index with every listed file's hash set to the hash of the body `DeepStressNet` serves for it.
    static func index() throws -> ContentIndex {
        let data = Fixture.appJSON { top in
            func fix(_ v: Any) -> Any {
                if var d = v as? [String: Any] {
                    if let u = d["url"] as? String, d["hash"] != nil, let url = URL(string: u) { d["hash"] = SHA256Hex.hash(DeepStressNet.body(url, 0)) }
                    for (k, x) in d { d[k] = fix(x) }
                    return d
                }
                if let a = v as? [Any] { return a.map(fix) }
                return v
            }
            top["pieces"] = fix(top["pieces"] as Any)
        }
        return try IndexDecoder.decode(data)
    }

    /// The app's keep pass, call for call (prefetch up to three rounds, then remove what the plan drops and forget
    /// what it forgets).
    static func keepPass(_ index: ContentIndex, _ f: Fetcher, _ store: FileStore) async {
        var tried = Set<String>()
        var plan: KeepPlan?
        var mark: KeepMark?
        for _ in 0..<3 {
            let (ledger, m) = await f.ledgerForKeeping()
            let p = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes())
            plan = p
            mark = m
            let todo = p.prefetch.filter { tried.insert(SiteURL.key($0.url)).inserted }
            if todo.isEmpty { break }
            for w in todo { _ = try? await f.file(w.url, expected: w.hash) }
        }
        guard let plan, let mark else { return }
        await f.drop(plan.drop, plannedAt: mark)
        let forget = plan.forget
        await f.updateLedger { l in for id in forget { l.opened.removeValue(forKey: id) } }
    }

    /// Opened pieces whose page is not on the device although the ledger says they are opened. A fresh plan does not
    /// fetch them either (opened pages are left to the reader), so they stay missing with no connection.
    static func lostOpened(_ index: ContentIndex, _ f: Fetcher, _ store: FileStore) async -> [String] {
        let ledger = await f.currentLedger()
        let plan = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes())
        var lost: [String] = []
        for id in ledger.opened.keys.sorted() {
            guard let p = index.pieces.first(where: { $0.id == id }), let h = p.hash else { continue }
            if !store.has(h) && !plan.prefetch.contains(where: { $0.url == p.url }) { lost.append(id) }
        }
        return lost
    }

    /// The exact order: the reader stores essay 5; the keep pass plans (the essay is stored but not yet opened, so it
    /// is not wanted); the page finishes loading and is marked opened; the keep pass removes what its plan drops.
    /// With `store.remove` the opened essay was then gone from the device, and no later keep pass fetched it; `drop`
    /// sees the newly opened piece and leaves the removal to the next plan.
    func testAnEssayStoredJustBeforeTheKeepPlanIsDroppedOnceOpened() async throws {
        let index = try Self.index()
        let net = DeepStressNet(maxDelay: 0, seed: 1)
        let store = try FileStore(root: tempDir())
        let f = Fetcher(client: net, store: store)
        await Self.keepPass(index, f, store)                       // the device keeps what it keeps by itself
        let piece = index.pieces.first { $0.id == Self.essay }!
        _ = try await f.file(piece.url, expected: piece.hash)      // the reader asks for the page
        XCTAssertTrue(store.has(piece.hash!))
        let (ledger, mark) = await f.ledgerForKeeping()             // the keep pass plans
        let plan = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes())
        XCTAssertTrue(plan.drop.contains(piece.hash!), "the plan made before markOpened drops the page just stored")
        await f.updateLedger { $0.opened[piece.id] = Ledger.Opened(at: Date(), bytes: piece.bytes ?? 0) }  // markOpened
        let removed = await f.drop(plan.drop, plannedAt: mark)       // the keep pass ends
        XCTAssertEqual(removed, [], "a piece opened after the plan: nothing is dropped, the next plan decides")
        await Self.keepPass(index, f, store)                       // markOpened's own keep pass
        let lost = await Self.lostOpened(index, f, store)
        print("DEEP keep: opened essays missing from the device after the interleaving: \(lost)")
        XCTAssertEqual(lost, [], "an essay the reader opened was removed by a keep plan made before it was marked opened")
    }

    /// The same race left to timing: 60 rounds of a keep pass and three readers opening essays at random moments.
    /// The reader is modelled as the app should behave once SAN-1's app half is in: the piece is marked opened when
    /// the reader starts it, then fetched and loaded (about 0 to 40 ms), then its own keep pass runs. Counts the rounds
    /// that lose an opened essay.
    func testReadersOpeningEssaysWhileKeepPassesRun() async throws {
        let index = try Self.index()
        let essays = OfflinePolicy.newest(index).map(\.id)
        let others = index.pieces.filter { $0.status.isShown && $0.kind == .essay && !essays.contains($0.id) }
        var lostRounds = 0, lostTotal = 0
        var r = DeepRNG(31)
        for round in 0..<60 {
            let net = DeepStressNet(maxDelay: 0.002, seed: UInt64(round))
            let store = try FileStore(root: tempDir())
            let f = Fetcher(client: net, store: store)
            await Self.keepPass(index, f, store)
            let delays = (0..<4).map { _ in UInt64(r.int(0...30)) * 1_000_000 }
            let loads = (0..<3).map { _ in UInt64(r.int(0...40)) * 1_000_000 }
            let picks = (0..<3).map { _ in r.pick(others) }
            await withTaskGroup(of: Void.self) { g in
                g.addTask {
                    try? await Task.sleep(nanoseconds: delays[3])
                    await Self.keepPass(index, f, store)
                }
                for k in 0..<3 {
                    let p = picks[k], wait = delays[k], load = loads[k]
                    g.addTask {
                        try? await Task.sleep(nanoseconds: wait)
                        await f.updateLedger { $0.opened[p.id] = Ledger.Opened(at: Date(), bytes: p.bytes ?? 0) }
                        _ = try? await f.file(p.url, expected: p.hash)
                        try? await Task.sleep(nanoseconds: load)
                        await Self.keepPass(index, f, store)   // markOpened starts a keep pass too
                    }
                }
            }
            let lost = await Self.lostOpened(index, f, store)
            if !lost.isEmpty { lostRounds += 1; lostTotal += lost.count }
        }
        print("DEEP keep race: \(lostRounds) of 60 rounds lost an opened essay (\(lostTotal) essays in all)")
        XCTAssertEqual(lostRounds, 0)
    }

    /// `drop` leaves alone a file stored after the plan (the reader's fetch landing, not yet opened) and a file served
    /// after the plan (the reader opening a page already on the device), and removes what nothing touched since.
    func testADropSkipsWhatWasStoredOrServedAfterThePlan() async throws {
        let index = try Self.index()
        let net = DeepStressNet(maxDelay: 0, seed: 2)
        let store = try FileStore(root: tempDir())
        let f = Fetcher(client: net, store: store)
        await Self.keepPass(index, f, store)
        let others = index.pieces.filter { $0.status.isShown && $0.kind == .essay && $0.hash != nil && !OfflinePolicy.newest(index).contains($0) }
        let a = others[0], b = others[1], c = others[2]
        for p in [a, b, c] { _ = try await f.file(p.url, expected: p.hash) }   // on the device, not wanted
        let (ledger, mark) = await f.ledgerForKeeping()
        let plan = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes())
        XCTAssertTrue(plan.drop.isSuperset(of: [a.hash!, b.hash!, c.hash!]))
        _ = try await f.file(a.url, expected: a.hash)                   // served after the plan
        store.remove(b.hash!)
        _ = try await f.file(b.url, expected: b.hash)                   // stored again after the plan
        let removed = await f.drop(plan.drop, plannedAt: mark)
        XCTAssertTrue(store.has(a.hash!), "a page served after the plan was dropped")
        XCTAssertTrue(store.has(b.hash!), "a page stored after the plan was dropped")
        XCTAssertFalse(store.has(c.hash!), "a page nothing touched since the plan stayed")
        XCTAssertTrue(removed.contains(c.hash!))
        XCTAssertFalse(removed.contains(a.hash!) || removed.contains(b.hash!))
    }

    /// Planning is pure: plans made on many threads from ledgers that change under them equal plans made on one.
    func testPlanningFromManyThreadsWhileTheLedgerChanges() throws {
        let index = try Self.index()
        var r = DeepRNG(41)
        var ledgers: [Ledger] = []
        var l = Ledger()
        for i in 0..<60 {
            let p = r.pick(index.pieces)
            l.opened[p.id] = .init(at: Date(timeIntervalSince1970: Double(i)), bytes: r.int(0...30_000_000))
            if r.chance(0.2) { l.keep = r.chance(0.5) ? [.essaysAndExperiments] : [.galleryPictures] }
            l.files[SiteURL.key(p.url)] = SHA256Hex.hash(Data("\(i)".utf8))
            ledgers.append(l)
        }
        let stored = Set(ledgers.flatMap { $0.files.values })
        let serial = ledgers.map { OfflinePolicy.plan(index: index, ledger: $0, stored: stored) }
        let bad = DeepBox<Int>(0)
        let all = ledgers
        DispatchQueue.concurrentPerform(iterations: 16) { t in
            for k in 0..<120 {
                let i = (k * 7 + t) % all.count
                if OfflinePolicy.plan(index: index, ledger: all[i], stored: stored) != serial[i] { bad.update { $0 += 1 } }
            }
        }
        XCTAssertEqual(bad.value, 0)
    }
}
