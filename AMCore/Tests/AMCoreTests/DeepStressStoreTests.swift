import Foundation
import XCTest
@testable import AMCore

/// Prints to standard error every 15 s while a stress test runs (unbuffered, so a run killed by its time limit still
/// shows whether it was making progress or stuck).
final class DeepTicker: @unchecked Sendable {
    private let lock = NSLock()
    private var stopped = false

    init(_ label: String, _ count: @escaping @Sendable () -> Int) {
        let start = Date()
        let t = Thread { [self] in
            while true {
                Thread.sleep(forTimeInterval: 15)
                if isStopped { return }
                FileHandle.standardError.write(Data("DEEP progress \(label): \(count()) operations after \(Int(Date().timeIntervalSince(start))) s\n".utf8))
            }
        }
        t.start()
    }

    var isStopped: Bool { lock.lock(); defer { lock.unlock() }; return stopped }
    func end() { lock.lock(); stopped = true; lock.unlock() }
}

/// Smaller files when DEEP_STRESS_SMALL=1 (the store's SHA-256 is plain Swift, very slow under TSan).
let deepStressSmall = ProcessInfo.processInfo.environment["DEEP_STRESS_SMALL"] == "1"

/// The file store and the ledger file from many threads at once (run under TSan and ASan).
final class DeepStressStoreTests: XCTestCase {
    /// 64 threads put the same eight files at once: no put fails, each file is stored once and whole, nothing is left
    /// half-written.
    func testConcurrentPutsOfTheSameFilesNeverFail() throws {
        let store = try FileStore(root: tempDir())
        var r = DeepRNG(21)
        let payloads = (0..<8).map { i in Data((0..<(1000 + i * (deepStressSmall ? 1000 : 40_000))).map { _ in UInt8(truncatingIfNeeded: r.next()) }) }
        let errors = DeepBox<[String]>([])
        let done = DeepBox<Int>(0)
        let ticker = DeepTicker("same files") { done.value }
        defer { ticker.end() }
        DispatchQueue.concurrentPerform(iterations: 64) { t in
            for k in 0..<8 {
                defer { done.update { $0 += 1 } }
                let p = payloads[(k + t) % 8]
                do { let h = try store.put(p); if h != SHA256Hex.hash(p) { errors.update { $0.append("wrong hash") } } } catch {
                    errors.update { $0.append("put failed: \(error)") }
                }
            }
        }
        XCTAssertEqual(store.allHashes(), Set(payloads.map(SHA256Hex.hash)))
        for p in payloads { XCTAssertEqual(store.data(SHA256Hex.hash(p)), p) }
        XCTAssertEqual((try? FileManager.default.contentsOfDirectory(atPath: store.temp.path)) ?? ["?"], [])
        if let e = errors.value.first { print("DEEP store same files: \(errors.value.count) failures, first \(e)") }
        XCTAssertEqual(errors.value, [])
    }

    /// Puts, removes, reads, listings and sizes from 32 threads at once: a read never returns a partial file, nothing
    /// crashes, no half-written file is left. A put that loses its file to a remove in the same instant is counted
    /// (it reports an I/O error for a file it could keep); see the DEEP line.
    func testPutRemoveReadAtOnce() throws {
        let store = try FileStore(root: tempDir())
        var r = DeepRNG(22)
        let payloads = (0..<6).map { i in Data((0..<(500 + i * (deepStressSmall ? 500 : 20_000))).map { _ in UInt8(truncatingIfNeeded: r.next()) }) }
        let hashes = payloads.map(SHA256Hex.hash)
        let partial = DeepBox<Int>(0), putErrors = DeepBox<[String]>([]), ops = DeepBox<Int>(0)
        let ticker = DeepTicker("put/remove/read") { ops.value }
        defer { ticker.end() }
        DispatchQueue.concurrentPerform(iterations: 32) { t in
            var g = DeepRNG(UInt64(200 + t))
            for _ in 0..<400 {
                let k = g.int(0...5)
                switch g.int(0...9) {
                case 0...3:
                    do { _ = try store.put(payloads[k]) } catch { putErrors.update { $0.append("\(error)") } }
                case 4...5: store.remove(hashes[k])
                case 6...7: if let d = store.data(hashes[k]), d != payloads[k] { partial.update { $0 += 1 } }
                case 8: _ = store.allHashes().filter { !hashes.contains($0) }.count
                default: _ = store.size()
                }
                ops.update { $0 += 1 }
            }
        }
        print("DEEP store put/remove/read: \(ops.value) operations, \(partial.value) partial reads, \(putErrors.value.count) put errors\(putErrors.value.first.map { ", first: \($0.prefix(200))" } ?? "")")
        XCTAssertEqual(partial.value, 0, "a read returned a partial file")
        XCTAssertEqual((try? FileManager.default.contentsOfDirectory(atPath: store.temp.path)) ?? ["?"], [], "half-written files left")
        XCTAssertTrue(store.allHashes().isSubset(of: Set(hashes)))
    }

    /// Sixteen threads save different ledgers to one file while sixteen read it: every read is one of the ledgers
    /// saved (never empty or damaged once the first save is done), and the last save is what a restart reads.
    func testLedgerSavedAndLoadedFromManyThreads() throws {
        let url = tempDir().appendingPathComponent("ledger.json")
        @Sendable func ledger(_ k: Int) -> Ledger {
            var l = Ledger()
            l.lastVisit = Date(timeIntervalSince1970: Double(k))
            for j in 0..<(k % 40) { l.files["https://artificial-minds.org/p\(j).html"] = String(repeating: "\(j % 10)", count: 64) }
            l.opened["\(k)"] = .init(at: Date(timeIntervalSince1970: Double(k)), bytes: k)
            if k % 3 == 0 { l.keep = [.galleryPictures] }
            return l
        }
        try ledger(0).save(to: url)
        let bad = DeepBox<[String]>([]), loads = DeepBox<Int>(0)
        DispatchQueue.concurrentPerform(iterations: 32) { t in
            if t < 16 {
                for i in 0..<50 {
                    let k = 1 + t * 50 + i
                    do { try ledger(k).save(to: url) } catch { bad.update { $0.append("save \(k): \(error)") } }
                }
            } else {
                for _ in 0..<200 {
                    let l = Ledger.load(from: url)
                    let k = Int(l.lastVisit?.timeIntervalSince1970 ?? -1)
                    if k < 0 || l != ledger(k) { bad.update { $0.append("a read gave a ledger never saved (lastVisit \(k))") } }
                    loads.update { $0 += 1 }
                }
            }
        }
        let leftovers = ((try? FileManager.default.contentsOfDirectory(atPath: url.deletingLastPathComponent().path)) ?? []).filter { $0 != "ledger.json" }
        print("DEEP ledger 800 saves and \(loads.value) loads at once: \(bad.value.count) bad, \(leftovers.count) stray files \(leftovers.prefix(3))")
        if let b = bad.value.first { print("DEEP ledger many threads, first: \(b)") }
        XCTAssertEqual(bad.value, [])
        XCTAssertEqual(leftovers, [], "temporary files of atomic writes left beside the ledger")
    }
}

/// A deliberate data race, run only with DEEP_STRESS_CANARY=1: proves the TSan build reports races at all, so a clean
/// TSan run means no race was seen, not that the sanitizer was off.
final class DeepStressCanaryTests: XCTestCase {
    func testSanitizerCanary() {
        guard ProcessInfo.processInfo.environment["DEEP_STRESS_CANARY"] == "1" else { return }
        final class Racy: @unchecked Sendable { var n = 0 }
        let r = Racy()
        DispatchQueue.concurrentPerform(iterations: 8) { _ in for _ in 0..<10_000 { r.n += 1 } }
        print("DEEP canary: \(r.n) of 80000")
    }
}
