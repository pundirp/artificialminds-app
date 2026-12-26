import Foundation
import XCTest
@testable import AMCore

// MARK: - Helpers shared by the Deep sync and store tests (DSS: "deep sync store")

/// SplitMix64: a small seeded generator, so every run tests exactly the same inputs.
struct DSSRandom {
    var state: UInt64
    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// 0 ..< n (0 when n is 0 or 1).
    mutating func int(_ n: Int) -> Int { n <= 1 ? 0 : Int(next() % UInt64(n)) }
    mutating func int(in r: ClosedRange<Int>) -> Int { r.lowerBound + int(r.upperBound - r.lowerBound + 1) }
    mutating func chance(_ p: Double) -> Bool { Double(next() >> 11) / 9_007_199_254_740_992.0 < p }
    mutating func pick<T>(_ a: [T]) -> T { a[int(a.count)] }

    mutating func bytes(_ n: Int) -> Data {
        var d = Data(capacity: n)
        for _ in 0..<n { d.append(UInt8(truncatingIfNeeded: next())) }
        return d
    }

    mutating func hex64() -> String {
        let digits = Array("0123456789abcdef")
        var s = ""
        for _ in 0..<64 { s.append(digits[int(16)]) }
        return s
    }

    mutating func shuffled<T>(_ a: [T]) -> [T] {
        var a = a
        if a.count > 1 { for i in stride(from: a.count - 1, to: 0, by: -1) { a.swapAt(i, int(i + 1)) } }
        return a
    }
}

/// A network that answers from a table, can wait before answering (as a slow line does), and records what it was
/// asked. Unknown addresses answer "offline".
actor DSSNet: HTTPClient {
    struct Step: Sendable {
        var delay: Double
        var result: Result<HTTPResponse, NetError>
    }

    private var routes: [String: [Step]] = [:]
    private(set) var log: [HTTPRequest] = []

    /// The answers for an address, in order; the last one repeats.
    func on(_ url: URL, delay: Double = 0, _ answers: Result<HTTPResponse, NetError>...) {
        routes[url.absoluteString] = answers.map { Step(delay: delay, result: $0) }
    }

    func onSteps(_ url: URL, _ steps: [Step]) { routes[url.absoluteString] = steps }

    func take(_ r: HTTPRequest) -> Step {
        log.append(r)
        let key = r.url.absoluteString
        guard var list = routes[key], !list.isEmpty else { return Step(delay: 0, result: .failure(.offline)) }
        let s = list.count > 1 ? list.removeFirst() : list[0]
        routes[key] = list
        return s
    }

    func count() -> Int { log.count }
    func count(of url: URL) -> Int { log.filter { $0.url == url }.count }
    func last() -> HTTPRequest? { log.last }

    nonisolated func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        let s = await take(request)
        if s.delay > 0 { try await Task.sleep(nanoseconds: UInt64(s.delay * 1_000_000_000)) }
        return try s.result.get()
    }
}

func dssOK(_ body: Data, etag: String? = nil) -> Result<HTTPResponse, NetError> {
    .success(HTTPResponse(status: 200, headers: etag.map { ["ETag": $0] } ?? [:], body: body))
}

func dssStatus(_ s: Int) -> Result<HTTPResponse, NetError> { .success(HTTPResponse(status: s)) }

/// Waits (up to `timeout` seconds) until `condition` holds.
func dssWait(_ timeout: Double = 5, _ condition: @Sendable () async -> Bool) async {
    let end = Date().addingTimeInterval(timeout)
    while Date() < end {
        if await condition() { return }
        try? await Task.sleep(nanoseconds: 10_000_000)
    }
}

/// Keeps the smallest failing input of a property, and prints it once as a "DEEP " line.
struct DSSSmallest {
    var size = Int.max
    var text: String?
    mutating func note(_ size: Int, _ text: String) { if size < self.size { self.size = size; self.text = text } }
    func report(_ name: String) { if let text { print("DEEP \(name): \(text)") } }
}

// MARK: - The file store and SHA-256

final class DeepFileStoreTests: XCTestCase {
    /// Over many generated payloads (empty, one byte, block boundaries, tens of kilobytes, repeats): put is named by
    /// content and idempotent, data gives the bytes back, allHashes and size add up, and removing changes exactly
    /// what was removed.
    func testPutIsContentAddressedIdempotentAndSizesAddUp() throws {
        let store = try FileStore(root: tempDir())
        var r = DSSRandom(seed: 42)
        var pool: [Data] = [Data(), Data([0]), Data([0xFF])]
        for _ in 0..<120 {
            let any = r.int(12_000)
            let n = r.pick([0, 1, 2, 55, 56, 63, 64, 65, 1000, 4096, any])
            pool.append(r.bytes(n))
        }
        var model: [String: Data] = [:]
        var smallest = DSSSmallest()
        for _ in 0..<400 {
            let d = r.pick(pool)
            let h = try store.put(d)
            if h != SHA256Hex.hash(d) { smallest.note(d.count, "put of \(d.count) bytes returned \(h)") }
            model[h] = d
        }
        smallest.report("FileStore.put")
        XCTAssertEqual(store.allHashes(), Set(model.keys))
        XCTAssertEqual(store.size(), model.values.reduce(0) { $0 + $1.count })
        for (h, d) in model {
            XCTAssertTrue(store.has(h))
            XCTAssertEqual(store.data(h), d, "\(d.count) bytes under \(h)")
        }
        // Everything in the pool, then everything again: the second pass adds no file and changes no size.
        for d in pool { try store.put(d) }
        let all = Set(pool.map { SHA256Hex.hash($0) })
        XCTAssertEqual(store.allHashes(), all)
        let names = try FileManager.default.contentsOfDirectory(atPath: store.files.path).count
        let size = store.size()
        for d in pool.reversed() { XCTAssertEqual(try store.put(d), SHA256Hex.hash(d)) }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: store.files.path).count, names)
        XCTAssertEqual(store.size(), size)
        let byHash = Dictionary(pool.map { (SHA256Hex.hash($0), $0) }, uniquingKeysWith: { a, _ in a })
        XCTAssertEqual(size, byHash.values.reduce(0) { $0 + $1.count })
        // Remove half (twice: the second is a no-op).
        let sorted = all.sorted()
        let gone = Set(sorted.prefix(sorted.count / 2)), rest = all.subtracting(gone)
        for h in gone { store.remove(h); store.remove(h) }
        XCTAssertEqual(store.allHashes(), rest)
        for h in gone { XCTAssertFalse(store.has(h)); XCTAssertNil(store.data(h)) }
        let sizeOf: (Set<String>) -> Int = { hs in hs.reduce(0) { t, h in t + (byHash[h]?.count ?? 0) } }
        XCTAssertEqual(store.size(), sizeOf(rest))
        XCTAssertEqual(store.size(of: gone), 0, "removed files count nothing")
        let some = Set(rest.sorted().prefix(5))
        XCTAssertEqual(store.size(of: some.union(["not-a-hash", "../files/x", String(repeating: "a", count: 64)])), sizeOf(some),
                       "unknown and invalid names count nothing")
        XCTAssertEqual(store.size(of: []), 0)
        // A removed file comes back whole when put again.
        if let h = gone.first, let d = byHash[h] {
            XCTAssertEqual(try store.put(d), h)
            XCTAssertEqual(store.data(h), d)
        }
    }

    /// The empty file is a file like any other: its hash is SHA-256 of nothing, it reads back as empty data (not as
    /// missing), and it counts zero bytes.
    func testTheEmptyFileIsKeptAndReadBack() throws {
        let store = try FileStore(root: tempDir())
        let h = try store.put(Data())
        XCTAssertEqual(h, "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        XCTAssertTrue(store.has(h))
        XCTAssertEqual(store.data(h), Data())
        XCTAssertEqual(store.allHashes(), [h])
        XCTAssertEqual(store.size(), 0)
    }

    /// Only 64 lower-case hex characters name a file: not upper case, not 63 or 65, not look-alike digits, not
    /// combining marks, zero-width characters, CR LF or paths. Names that are not hashes read nothing and remove
    /// nothing.
    func testOnlyLowerCaseHexOf64NamesAFile() throws {
        let store = try FileStore(root: tempDir())
        let real = try store.put(Data("kept".utf8))
        let lower = Set("0123456789abcdef".unicodeScalars)
        func reference(_ s: String) -> Bool { s.unicodeScalars.count == 64 && s.unicodeScalars.allSatisfy { lower.contains($0) } }
        var cases: [String] = [real, real.uppercased(), String(real.dropLast()), real + "0", " " + String(real.dropFirst()),
                               String(real.dropLast()) + "\n", String(repeating: "g", count: 64), "../" + String(real.dropFirst(3)), "", "0",
                     String(repeating: "\u{FF10}", count: 64),            // full-width zero
                     String(repeating: "\u{0663}", count: 64),            // Arabic-Indic three
                     String(real.dropLast()) + "e\u{301}",                // a combining mark
                     String(real.prefix(32)) + "\u{200B}" + String(real.suffix(31)),
                     String(real.prefix(62)) + "\r\n"]
        var r = DSSRandom(seed: 64)
        let alphabet = Array("0123456789abcdefABCDEFg/.\u{E9}\u{0663}\u{200B}\r\n")
        for _ in 0..<3_000 {
            let n = r.int(in: 60...66)
            var s = ""
            for _ in 0..<n { s.append(r.chance(0.9) ? r.pick(Array("0123456789abcdef")) : r.pick(alphabet)) }
            cases.append(s)
        }
        var smallest = DSSSmallest()
        for s in cases {
            let want = reference(s)
            if FileStore.isHash(s) != want { smallest.note(s.utf8.count, "isHash(\(s.debugDescription)) = \(!want)") }
            XCTAssertEqual(FileStore.isHash(s), want, s.debugDescription)
            if !want {
                XCTAssertFalse(store.has(s), s.debugDescription)
                XCTAssertNil(store.data(s), s.debugDescription)
                store.remove(s)
            }
        }
        smallest.report("FileStore.isHash")
        XCTAssertEqual(store.data(real), Data("kept".utf8), "no odd name removed the kept file")
    }

    /// Many writers at once, with overlapping payloads in different orders: every file ends whole, under its hash,
    /// once, and no temporary file is left behind.
    func testConcurrentPutsOfOverlappingPayloads() async throws {
        let store = try FileStore(root: tempDir())
        var r = DSSRandom(seed: 77)
        var made: [Data] = []
        for i in 0..<60 {
            let n = i % 7 == 0 ? 0 : r.int(in: 1...10_000)
            made.append(r.bytes(n))
        }
        let pool = made
        var orders: [[Int]] = []
        for _ in 0..<16 { orders.append(Array(r.shuffled(Array(pool.indices)).prefix(45))) }
        let plan = orders
        await withTaskGroup(of: Void.self) { g in
            for order in plan {
                g.addTask { for i in order { _ = try? store.put(pool[i]) } }
            }
        }
        let used = Set(plan.flatMap { $0 })
        let want = Set(used.map { SHA256Hex.hash(pool[$0]) })
        XCTAssertEqual(store.allHashes(), want)
        for i in used { XCTAssertEqual(store.data(SHA256Hex.hash(pool[i])), pool[i], "payload \(i)") }
        let left = (try? FileManager.default.contentsOfDirectory(atPath: store.temp.path)) ?? []
        XCTAssertEqual(left, [], "temporary files left behind")
    }

    /// Clearing half-written files after a crash touches the temporary folder only.
    func testSweepTemporaryClearsOnlyHalfWrittenFiles() throws {
        let store = try FileStore(root: tempDir())
        let a = try store.put(Data("a".utf8)), b = try store.put(Data("b".utf8))
        for name in ["x", "y", UUID().uuidString] {
            try Data("half".utf8).write(to: store.temp.appendingPathComponent(name))
        }
        store.sweepTemporary()
        XCTAssertEqual((try? FileManager.default.contentsOfDirectory(atPath: store.temp.path)) ?? ["?"], [])
        XCTAssertEqual(store.allHashes(), [a, b])
        store.sweepTemporary()   // nothing to sweep: no harm
        XCTAssertEqual(store.data(a), Data("a".utf8))
        // A store opened again on the same folder sees the same files.
        let again = try FileStore(root: store.root)
        XCTAssertEqual(again.allHashes(), [a, b])
    }

    /// A store whose folder cannot be made (a file is in the way) says so with an error, never a crash.
    func testAStoreWhereAFileIsInTheWayFails() throws {
        let file = tempDir().appendingPathComponent("not-a-folder")
        try Data("x".utf8).write(to: file)
        do {
            _ = try FileStore(root: file)
            XCTFail("a store was opened inside a file")
        } catch let e as StoreError {
            if case .io = e {} else { XCTFail("\(e)") }
        }
    }
}

// MARK: - The ledger

final class DeepLedgerTests: XCTestCase {
    static let keys = ["https://artificial-minds.org/a/a.html", "https://artificial-minds.org/caf%C3%A9/e\u{301}.html",
                       "\u{05E9}\u{05DC}\u{05D5}\u{05DD}", "\u{1F469}\u{200D}\u{1F469}\u{200D}\u{1F467}", "a\u{200B}b",
                       "line\r\nbreak", "", "\"quoted\\", "tab\there", "\u{0}nul", String(repeating: "k", count: 3_000)]
    static let urls = ["https://artificial-minds.org/x/y.webp", "https://artificial-minds.org/caf%C3%A9.webp",
                       "https://artificial-minds.org/a.webp?v=1", "https://www.artificial-minds.org/b.css",
                       "https://artificial-minds.org/", "https://artificial-minds.org/%F0%9F%98%80.png"].map { URL(string: $0)! }

    static func ledger(_ r: inout DSSRandom) -> Ledger {
        var l = Ledger()
        for _ in 0..<r.int(12) { l.files[r.pick(keys) + "\(r.int(50))"] = r.hex64() }
        for _ in 0..<r.int(10) {
            let at = r.chance(0.1) ? r.pick([Date.distantPast, Date.distantFuture, Date(timeIntervalSince1970: 0)])
                : Date(timeIntervalSince1970: Double(r.int(8_000_000_000)) / 64 - 1_000_000_000)
            let any = r.int(1 << 40)
            let bytes = r.pick([0, 1, -1, 1_500_000, 999_999_999_999_999, any])
            l.opened[r.pick(keys) + "\(r.int(50))"] = .init(at: at, bytes: bytes)
        }
        for k in KeepSet.allCases where r.chance(0.5) { l.keep.insert(k) }
        if r.chance(0.6) { l.lastVisit = Date(timeIntervalSinceReferenceDate: Double(r.int(1 << 30)) / 8) }
        for _ in 0..<r.int(6) { l.assets[r.pick(keys) + "\(r.int(50))"] = (0..<r.int(5)).map { _ in r.pick(urls) } }
        return l
    }

    /// Any ledger saves and loads back equal (Unicode, CR LF, NUL and very long keys, dates far in the past and
    /// future, negative and huge sizes), and saving the same ledger twice writes the same bytes.
    func testSaveLoadRoundTripsOverGeneratedLedgers() throws {
        let dir = tempDir()
        var r = DSSRandom(seed: 2026)
        var smallest = DSSSmallest()
        for i in 0..<150 {
            let l = Self.ledger(&r)
            let a = dir.appendingPathComponent("a\(i).json"), b = dir.appendingPathComponent("b\(i).json")
            try l.save(to: a)
            try l.save(to: b)
            let back = Ledger.load(from: a)
            if back != l { smallest.note(l.files.count + l.opened.count + l.assets.count, "ledger \(i) came back as \(back)") }
            XCTAssertEqual(back, l, "ledger \(i)")
            XCTAssertEqual(try Data(contentsOf: a), try Data(contentsOf: b), "ledger \(i): two saves differ")
            // Saving what was loaded loads equal again.
            try back.save(to: b)
            XCTAssertEqual(Ledger.load(from: b), l, "ledger \(i), second generation")
        }
        smallest.report("Ledger round trip")
    }

    /// A damaged ledger file (cut at every length, random bytes, the wrong JSON shape, a folder in its place, no file)
    /// loads as an empty ledger and never crashes the app.
    func testDamagedLedgerFilesLoadEmpty() throws {
        let dir = tempDir()
        var r = DSSRandom(seed: 404)
        var l = Self.ledger(&r)
        l.files["https://artificial-minds.org/a.html"] = r.hex64()
        l.keep = [.essaysAndExperiments]
        let file = dir.appendingPathComponent("ledger.json")
        try l.save(to: file)
        let whole = try Data(contentsOf: file)
        XCTAssertEqual(Ledger.load(from: file), l)
        let step = max(1, whole.count / 2_000)
        var smallest = DSSSmallest()
        for cut in stride(from: 0, to: whole.count, by: step) {
            try whole.prefix(cut).write(to: file)
            let got = Ledger.load(from: file)
            if got != Ledger() { smallest.note(cut, "a ledger cut at \(cut) of \(whole.count) bytes loaded as \(got)") }
            XCTAssertEqual(got, Ledger(), "cut at \(cut)")
        }
        smallest.report("damaged ledger")
        for _ in 0..<200 {
            let n = r.int(400)
            try r.bytes(n).write(to: file)
            XCTAssertEqual(Ledger.load(from: file), Ledger())
        }
        for text in ["", " ", "null", "[]", "{", "\"ledger\"", "42", "{\"files\":5}", "{\"opened\":{\"x\":{\"at\":\"yesterday\",\"bytes\":1}}}",
                     "{\"keep\":[\"essaysAndExperiments\",\"somethingNew\"]}", "{\"assets\":{\"k\":[\"not a url\"]}}",
                     "{\"opened\":{\"x\":{\"at\":1e400,\"bytes\":1}}}", "{\"opened\":{\"x\":{\"at\":0,\"bytes\":1e30}}}"] {
            try Data(text.utf8).write(to: file)
            _ = Ledger.load(from: file)   // refused or read; never a crash
        }
        for text in ["", "null", "[]", "{", "42"] {
            try Data(text.utf8).write(to: file)
            XCTAssertEqual(Ledger.load(from: file), Ledger(), text)
        }
        XCTAssertEqual(Ledger.load(from: dir), Ledger(), "a folder where the file should be")
        XCTAssertEqual(Ledger.load(from: dir.appendingPathComponent("missing.json")), Ledger())
    }

    /// A ledger written by an older build (fields missing) or a newer one (fields added) still loads what it has.
    func testOlderAndNewerLedgersLoadWhatTheyHave() throws {
        let file = tempDir().appendingPathComponent("ledger.json")
        let h = String(repeating: "a", count: 64)
        try Data("{\"files\":{\"https://artificial-minds.org/a.html\":\"\(h)\"}}".utf8).write(to: file)
        var want = Ledger()
        want.files["https://artificial-minds.org/a.html"] = h
        XCTAssertEqual(Ledger.load(from: file), want)
        try Data("{\"keep\":[\"galleryPictures\"],\"lastVisit\":0,\"future\":{\"x\":[1,2,3]},\"opened\":{}}".utf8).write(to: file)
        var want2 = Ledger()
        want2.keep = [.galleryPictures]
        want2.lastVisit = Date(timeIntervalSinceReferenceDate: 0)
        XCTAssertEqual(Ledger.load(from: file), want2)
        try Data("{}".utf8).write(to: file)
        XCTAssertEqual(Ledger.load(from: file), Ledger())
    }

    /// A page's files: its own, then what its style sheets load, three levels deep, each once, in breadth-first
    /// order; a cycle between sheets ends; a query or fragment names the same file.
    func testAssetsOfFollowsSheetsThreeLevelsAndEndsOnCycles() {
        func u(_ s: String) -> URL { URL(string: "https://artificial-minds.org/" + s)! }
        var l = Ledger()
        let page = u("p/page.html")
        l.assets[SiteURL.key(page)] = [u("p/img.webp"), u("s/one.css"), u("p/img.webp#again")]
        l.assets[SiteURL.key(u("s/one.css?v=2"))] = [u("s/two.css"), u("f/a.woff2")]
        l.assets[SiteURL.key(u("s/two.css"))] = [u("f/b.woff2"), u("s/one.css")]
        l.assets[SiteURL.key(u("f/b.woff2"))] = [u("too/deep.webp")]
        XCTAssertEqual(l.assets(of: page).map { SiteURL.key($0) },
                       ["p/img.webp", "s/one.css", "s/two.css", "f/a.woff2", "f/b.woff2"].map { "https://artificial-minds.org/" + $0 })
        XCTAssertEqual(l.assets(of: u("nothing.html")), [])
        XCTAssertEqual(l.assets(of: URL(string: "https://WWW.artificial-minds.org/p/page.html?x=1#y")!).count, 5,
                       "the same page by another spelling of its address")

        // Random graphs with cycles and self-links: every file within three steps once, nothing further.
        var r = DSSRandom(seed: 3)
        var smallest = DSSSmallest()
        for trial in 0..<60 {
            let n = r.int(in: 2...120)
            let nodes = (0..<n).map { u("n\($0).css") }
            var g = Ledger()
            var edges: [Int: [Int]] = [:]
            for i in 0..<n where r.chance(0.8) {
                let out = (0..<r.int(6)).map { _ in r.int(n) }
                edges[i] = out
                g.assets[SiteURL.key(nodes[i])] = out.map { nodes[$0] }
            }
            var dist: [Int: Int] = [0: 0], frontier = [0]
            while !frontier.isEmpty {
                var next: [Int] = []
                for i in frontier { for j in edges[i] ?? [] where dist[j] == nil { dist[j] = dist[i]! + 1; next.append(j) } }
                frontier = next
            }
            let want = Set(dist.filter { $0.value >= 1 && $0.value <= 3 }.map { SiteURL.key(nodes[$0.key]) })
            let got = g.assets(of: nodes[0]).map { SiteURL.key($0) }
            XCTAssertEqual(got.count, Set(got).count, "trial \(trial): a file listed twice")
            let gotOthers = Set(got).subtracting([SiteURL.key(nodes[0])])
            if gotOthers != want { smallest.note(n, "graph \(edges) gave \(got.sorted()), want \(want.sorted())") }
            XCTAssertEqual(gotOthers, want, "trial \(trial)")
        }
        smallest.report("Ledger.assets(of:)")
    }
}
