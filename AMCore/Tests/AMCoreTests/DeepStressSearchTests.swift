import Foundation
import XCTest
@testable import AMCore

/// The search from many threads (run under TSan): the engine's typo cache (`near`, behind a lock), the shared
/// character-folding cache (`FoldCache`), the variant patterns (one NSRegularExpression each, shared by every search)
/// and engines built while others search.
final class DeepStressSearchTests: XCTestCase {
    /// One engine, 24 threads, every pass, typos (each a first lookup in the typo cache) and the fuzz queries with
    /// awkward Unicode (first foldings): every answer equals the answer of one thread on another engine.
    func testOneEngineFromManyThreads() throws {
        let data = Fixture.data("search-index.json")
        var qs = DeepSearch.queries(220, seed: 77)
        qs += Fixture.json("fuzz-queries.json", as: SearchParityTests.Queries.self).queries.map(\.q).prefix(200)
        var r = DeepRNG(5)
        for _ in 0..<60 { qs.append(r.string(deepTextParts, 2...8)) }
        let reference = SearchEngine(index: try SearchIndex.decode(data))
        let passes: [SearchPass] = [.typing, .paused, .entered]
        var serial: [SearchResults] = []
        for q in qs { for p in passes { serial.append(reference.search(q, pass: p)) } }
        let shared = SearchEngine(index: try SearchIndex.decode(data))
        let bad = DeepBox<[String]>([])
        let started = Date()
        let queries = qs, answers = serial
        DispatchQueue.concurrentPerform(iterations: 24) { t in
            var g = DeepRNG(UInt64(500 + t))
            for _ in 0..<150 {
                let k = g.int(0...(answers.count - 1))
                if shared.search(queries[k / 3], pass: passes[k % 3]) != answers[k] { bad.update { $0.append("[\(passes[k % 3])] \(deepShow(queries[k / 3]))") } }
            }
        }
        print(String(format: "DEEP search: 3600 searches on 24 threads in %.2f s, %d differ", Date().timeIntervalSince(started), bad.value.count))
        if let b = bad.value.min(by: { $0.count < $1.count }) { print("DEEP search many threads, smallest differing: \(b)") }
        XCTAssertEqual(bad.value, [])
    }

    /// Engines built on eight threads while eight others search a shared engine: every engine answers as the reference.
    func testEnginesBuiltWhileOthersSearch() throws {
        let data = Fixture.data("search-index.json")
        let qs = DeepSearch.queries(60, seed: 78)
        let reference = SearchEngine(index: try SearchIndex.decode(data))
        let serial = qs.map { reference.search($0, pass: .paused) }
        let shared = SearchEngine(index: try SearchIndex.decode(data))
        let bad = DeepBox<[String]>([])
        DispatchQueue.concurrentPerform(iterations: 16) { t in
            if t < 8 {
                guard let idx = try? SearchIndex.decode(data) else { bad.update { $0.append("decode failed") }; return }
                let e = SearchEngine(index: idx)
                for i in stride(from: t, to: qs.count, by: 8) where e.search(qs[i], pass: .paused) != serial[i] { bad.update { $0.append("built \(qs[i])") } }
            } else {
                for i in 0..<qs.count where shared.search(qs[(i + t) % qs.count], pass: .paused) != serial[(i + t) % qs.count] { bad.update { $0.append("shared \(qs[(i + t) % qs.count])") } }
            }
        }
        XCTAssertEqual(bad.value, [])
    }
}
