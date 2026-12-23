import Foundation
import XCTest
@testable import AMCore

/// Tests written from mutation testing (Tests/tools/mutate.py, .github/workflows/mutation.yml on tests/hunt-mutation):
/// each one pins down a behaviour that a surviving mutant changed while all 308 earlier tests still passed. The mutant
/// each test kills is named above it (file:line as of main e4c40d9).

private let site = "https://artificial-minds.org"
private func u(_ s: String) -> URL { URL(string: s.hasPrefix("http") ? s : site + s)! }
private var utc: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
private func at(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

// MARK: - Store and policy

final class DeepMutationStoreTests: XCTestCase {
    /// FileStore.swift:105-108 (every mutant of isDiskFull survived): which errors mean "the device is full". Settings
    /// shows "Not enough space on this device." only for these (AppModel catches StoreError.full).
    func testDiskFullIsRecognisedInEveryShapeAndNothingElseIs() {
        let posixFull = NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))
        XCTAssertTrue(FileStore.isDiskFull(NSError(domain: NSCocoaErrorDomain, code: NSFileWriteOutOfSpaceError)))
        XCTAssertTrue(FileStore.isDiskFull(CocoaError(.fileWriteOutOfSpace)))
        XCTAssertTrue(FileStore.isDiskFull(posixFull))
        XCTAssertTrue(FileStore.isDiskFull(NSError(domain: NSCocoaErrorDomain, code: NSFileWriteUnknownError,
                                                   userInfo: [NSUnderlyingErrorKey: posixFull])), "full, one level down")
        XCTAssertFalse(FileStore.isDiskFull(NSError(domain: NSCocoaErrorDomain, code: NSFileWriteNoPermissionError)))
        XCTAssertFalse(FileStore.isDiskFull(NSError(domain: NSPOSIXErrorDomain, code: Int(EACCES))))
        // The right number in the wrong domain is not "full" (kills && -> || on both lines).
        XCTAssertFalse(FileStore.isDiskFull(NSError(domain: NSCocoaErrorDomain, code: Int(ENOSPC))))
        XCTAssertFalse(FileStore.isDiskFull(NSError(domain: NSPOSIXErrorDomain, code: NSFileWriteOutOfSpaceError)))
        XCTAssertFalse(FileStore.isDiskFull(NSError(domain: "Elsewhere", code: Int(ENOSPC))))
        XCTAssertFalse(FileStore.isDiskFull(NetError.offline))
    }

    /// The error a real full disk gives on this platform is recognised (Linux: /dev/full always answers ENOSPC).
    func testARealOutOfSpaceWriteIsRecognised() throws {
        guard FileManager.default.fileExists(atPath: "/dev/full") else { throw XCTSkip("no /dev/full") }
        do {
            try Data(repeating: 7, count: 4096).write(to: URL(fileURLWithPath: "/dev/full"))
            XCTFail("a write to /dev/full succeeded")
        } catch {
            print("DEEP /dev/full error: \(error as NSError)")
            XCTAssertTrue(FileStore.isDiskFull(error), "\(error)")
        }
    }

    /// FileStore.swift:63 `if !(Self.isDiskFull(error))` survived: an ordinary write failure must be .io, never .full.
    func testAWriteThatFailsForAnotherReasonIsNotFull() throws {
        let root = tempDir()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        let files = root.appendingPathComponent("files")
        try FileManager.default.removeItem(at: files)
        try Data("not a folder".utf8).write(to: files)   // a rename into files/<hash> now fails (not a directory)
        XCTAssertThrowsError(try store.put(Data("hello".utf8))) { e in
            guard case StoreError.io = e else { return XCTFail("want .io, got \(e)") }
        }
        let left = (try? FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("tmp").path)) ?? []
        XCTAssertEqual(left, [], "a failed write leaves no half-written file")
    }

    /// FileStore.swift:27, 66, 98-99 (Apple only, so no Linux test can see them): the store's folder is excluded from
    /// iCloud backup after a write.
    func testTheStoreIsExcludedFromBackup() throws {
        #if canImport(Darwin)
        let root = tempDir()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        try store.put(Data("x".utf8))
        XCTAssertEqual(try root.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
        #else
        throw XCTSkip("backup exclusion exists only on Apple platforms")
        #endif
    }

    /// OfflinePolicy.swift:123-125: when the index lists every page's files, the Settings size is the index's own total,
    /// not the size measured when the app was built; the gallery's size still comes from the measurement.
    func testIndexThatListsEveryFileGivesTheSizeItself() throws {
        let data = Fixture.appJSON { top in
            var pieces = top["pieces"] as! [[String: Any]]
            for i in pieces.indices where ["essay", "experiment"].contains(pieces[i]["kind"] as? String) {
                pieces[i]["files"] = [["url": "/files/\(i).png", "bytes": 1000 + i]]
            }
            top["pieces"] = pieces
        }
        let index = try IndexDecoder.decode(data)
        let own = try XCTUnwrap(OfflinePolicy.size(of: .essaysAndExperiments, index: index))
        let measured: [KeepSet: Int] = [.essaysAndExperiments: 1, .galleryPictures: 7]
        XCTAssertEqual(OfflinePolicy.size(of: .essaysAndExperiments, index: index, measured: measured), own)
        XCTAssertEqual(OfflinePolicy.size(of: .galleryPictures, index: index, measured: measured), 7)
        // And the fixture as published (no files listed) still uses the measurement.
        XCTAssertEqual(OfflinePolicy.size(of: .essaysAndExperiments, index: Fixture.index, measured: measured), 1)
    }

    /// OfflinePolicy.swift:47 `add(p.image?.url ...)` deleted survived: a newest essay's own picture is kept and fetched.
    func testANewestEssaysPictureIsKept() throws {
        let index = try IndexDecoder.decode(Fixture.appJSON { top in
            Fixture.piece(&top, "2b") { $0["image"] = ["url": "/og/only-this-image.jpg", "width": 10, "height": 10] }
        })
        XCTAssertTrue(OfflinePolicy.newest(index).contains { $0.id == "2b" })
        let plan = OfflinePolicy.plan(index: index, ledger: Ledger(), stored: [])
        let key = SiteURL.key(u("/og/only-this-image.jpg"))
        XCTAssertEqual(plan.retain.first { SiteURL.key($0.url) == key }?.reason, .newest)
        XCTAssertTrue(plan.prefetch.contains { SiteURL.key($0.url) == key })
    }

    /// IndexDecoder.swift:193 `n > 0` survived: a size of 0 is a size, not a missing one.
    func testZeroBytesIsASize() throws {
        let index = try IndexDecoder.decode(Fixture.appJSON { top in Fixture.piece(&top, "2b") { $0["bytes"] = 0 } })
        XCTAssertEqual(index.pieces.first { $0.id == "2b" }?.bytes, 0)
    }
}

// MARK: - Sync

final class DeepMutationSyncTests: XCTestCase {
    /// Fetcher.swift:171 (the style sheet branch removed or negated) survived: a style sheet fetched from the network
    /// has its fonts and pictures learnt, so a page that uses it opens whole with no connection; a picture learns none.
    func testAFetchedStyleSheetTeachesItsFiles() async throws {
        let net = FakeNetwork()
        let css = u("/css/site.css"), png = u("/img/plain.png")
        await net.on(css.absoluteString, .success(HTTPResponse(status: 200, body: Data(
            "body{background:url(bg.png)} @font-face{src:url('/fonts/a.woff2') format('woff2')}".utf8))))
        // Also keep a UTF-8 control, since a PNG cannot be decoded as UTF-8 even if the CSS guard is removed.
        let note = u("/img/note.txt")
        await net.on(note.absoluteString, .success(HTTPResponse(status: 200, body: Data("url(not-a-file.png)".utf8))))
        let image = ImageFixtures.pngWithCSSComment
        XCTAssertNotNil(image.range(of: Data("url(not-a-file.png)".utf8)))
        await net.on(png.absoluteString, .success(HTTPResponse(status: 200, body: image)))
        let fetcher = Fetcher(client: net, store: try FileStore(root: tempDir()))
        _ = try await fetcher.file(css, expected: nil)
        _ = try await fetcher.file(png, expected: nil)
        _ = try await fetcher.file(note, expected: nil)
        let ledger = await fetcher.currentLedger()
        let learnt = Set((ledger.assets[SiteURL.key(css)] ?? []).map(SiteURL.key))
        XCTAssertEqual(learnt, [SiteURL.key(u("/css/bg.png")), SiteURL.key(u("/fonts/a.woff2"))])
        XCTAssertNil(ledger.assets[SiteURL.key(png)], "a picture loads nothing")
        XCTAssertNil(ledger.assets[SiteURL.key(note)], "plain text is not a style sheet")
        XCTAssertTrue(ledger.assets(of: css).contains { SiteURL.key($0) == SiteURL.key(u("/fonts/a.woff2")) })
    }

    private func body() -> Data { Fixture.appJSON }

    /// IndexSync.swift:68 (createDirectory deleted, or not intermediate) survived: a folder that does not exist yet is made.
    func testIndexSyncMakesItsFolder() async throws {
        let folder = tempDir().appendingPathComponent("a/b/c", isDirectory: true)
        let net = FakeNetwork()
        await net.on(IndexSync.address.absoluteString, .success(HTTPResponse(status: 200, body: body())))
        let sync = IndexSync(client: net, folder: folder)
        let out = await sync.refresh(now: at("2026-12-14T10:00:00Z"))
        guard case .updated = out else { return XCTFail("want updated, got \(out)") }
        let again = IndexSync(client: net, folder: folder)
        let stored = await again.loadStored(starter: nil)
        XCTAssertNotNil(stored, "the index kept on the first launch is read on the next")
    }

    /// IndexSync.swift:118 and 128 (saveMeta deleted) survived: the ETag of the copy on the device outlives a relaunch,
    /// both after a new index and after the same bytes came again under a new ETag.
    func testTheETagOutlivesARelaunch() async throws {
        let folder = tempDir()
        let net = FakeNetwork()
        let a = IndexSync.address.absoluteString
        await net.on(a, .success(HTTPResponse(status: 200, headers: ["ETag": "\"one\""], body: body())))
        let first = IndexSync(client: net, folder: folder)
        _ = await first.loadStored(starter: nil)
        let o1 = await first.refresh(now: at("2026-12-14T10:00:00Z"))
        guard case .updated = o1 else { return XCTFail("want updated, got \(o1)") }

        await net.on(a, .success(HTTPResponse(status: 304)))
        let second = IndexSync(client: net, folder: folder)
        _ = await second.loadStored(starter: nil)
        let o2 = await second.refresh(now: at("2026-12-14T11:00:00Z"))
        XCTAssertEqual(o2, .unchanged)
        var sent = await net.requests().last?.headers["If-None-Match"]
        XCTAssertEqual(sent, "\"one\"", "the new index's ETag was not kept")

        await net.on(a, .success(HTTPResponse(status: 200, headers: ["ETag": "\"one-again\""], body: body())))
        let o3 = await second.refresh(now: at("2026-12-14T12:00:00Z"))
        XCTAssertEqual(o3, .unchanged)
        await net.on(a, .success(HTTPResponse(status: 304)))
        let third = IndexSync(client: net, folder: folder)
        _ = await third.loadStored(starter: nil)
        _ = await third.refresh(now: at("2026-12-14T13:00:00Z"))
        sent = await net.requests().last?.headers["If-None-Match"]
        XCTAssertEqual(sent, "\"one-again\"", "the ETag of the same bytes served again was not kept")
    }

    /// IndexSync.swift:94 (saveMeta deleted) survived: a failed ask still counts towards "at most every 10 minutes"
    /// across a relaunch; and IndexSync.swift:90 `now > last` survived: the same moment twice asks once.
    func testTheTenMinuteRuleHoldsAcrossRelaunchAndAtTheSameMoment() async throws {
        let folder = tempDir()
        let net = FakeNetwork()   // no route: every ask fails as offline
        let t = at("2026-12-14T10:00:00Z")
        let first = IndexSync(client: net, folder: folder)
        let o1 = await first.refresh(now: t)
        XCTAssertEqual(o1, .failed(.offline))
        let o2 = await first.refresh(now: t)
        XCTAssertEqual(o2, .skipped, "asked twice at the same moment")
        let second = IndexSync(client: net, folder: folder)
        let o3 = await second.refresh(now: t.addingTimeInterval(60))
        XCTAssertEqual(o3, .skipped, "a relaunch a minute after a failed ask asked again")
        let asked = await net.requests().count
        XCTAssertEqual(asked, 1)
    }
}

// MARK: - Links

final class DeepMutationLinkTests: XCTestCase {
    /// LinkRouter.swift:64 `|| -> &&` survived: an address that the index's list of moves leads to the open piece is the
    /// same page (a place on it), never a second copy of it.
    func testAListedMoveToTheOpenPieceIsTheSamePage() throws {
        // Piece 5 lists its old address in `was` too; take that away so only the list of moves knows it.
        let index = try IndexDecoder.decode(Fixture.appJSON { top in Fixture.piece(&top, "5") { $0["was"] = [] } })
        let router = LinkRouter(index: index)
        let open = try XCTUnwrap(index.pieces.first { $0.id == "5" })
        XCTAssertTrue(open.was.isEmpty)
        let old = u("/artificial-mind-of-your-own/an-artificial-mind-of-your-own.html#memory")
        XCTAssertEqual(router.route(old), .reader(pieceID: "5", fragment: "memory"))
        XCTAssertEqual(router.route(old, current: open), .samePage(fragment: "memory"))
    }

    /// LinkRouter.swift:140 `kind != .gallery` survived: with no top-level "gallery" in the index, the gallery piece's
    /// companion page still opens the gallery tab, and a picture's address on it the viewer.
    func testTheGalleryIsFoundThroughItsPieceWhenTheIndexNamesNone() throws {
        let index = try IndexDecoder.decode(Fixture.appJSON { $0.removeValue(forKey: "gallery") })
        XCTAssertNil(index.gallery)
        let router = LinkRouter(index: index)
        XCTAssertEqual(router.route(u("/stillpoint/collection.html")), .gallery)
        XCTAssertEqual(router.route(u("/stillpoint/collection.html#what-lay-here")), .picture(id: "what-lay-here"))
    }

    /// SiteURL.swift:29 (the empty path made "/") survived: the bare host is the root, as an address and as a key.
    func testTheBareHostIsTheRoot() {
        XCTAssertEqual(SiteURL.key(u("https://artificial-minds.org")), SiteURL.key(SiteURL.root))
        XCTAssertEqual(SiteURL.canonical(u("https://www.artificial-minds.org")), SiteURL.root)
        XCTAssertEqual(SiteURL.key(u("https://artificial-minds.org")), SiteURL.key(u("/index.html")))
    }

    /// SiteURL.swift:81 `i + 1 <`, `i + 3 <` and `<=` survived: an escape in the last three characters of a path is
    /// read like any other, and a cut-off escape at the end stays as written (and must never read past the end).
    func testEscapesAtTheEndOfAPath() {
        XCTAssertEqual(SiteURL.key(u("/about/abou%74")), SiteURL.key(u("/about/about")))
        XCTAssertEqual(SiteURL.key(u("/about/about.htm%6C")), SiteURL.key(u("/about/about.html")))
        XCTAssertEqual(SiteURL.decodingUnreserved("/a%41"), "/aA")
        XCTAssertEqual(SiteURL.decodingUnreserved("/a%4"), "/a%4")
        XCTAssertEqual(SiteURL.decodingUnreserved("/a%"), "/a%")
        XCTAssertEqual(SiteURL.decodingUnreserved("%"), "%")
        XCTAssertEqual(SiteURL.decodingUnreserved("%4"), "%4")
        XCTAssertEqual(SiteURL.decodingUnreserved("%2F"), "%2F", "a reserved character stays escaped")
    }
}

// MARK: - Today, lists, places

final class DeepMutationListsTests: XCTestCase {
    /// TodaysPicture.swift:49 `max -> min` survived: when the day's picture and the next one are both retired, the day
    /// shows the first picture after them that can be shown, in the app and in the widget alike (never none).
    func testTwoRetiredPicturesInARowAreSkipped() throws {
        let ids = ["eight-hundred-years-on-one-stone", "what-lay-here", "held-up-to-the-window", "nearer-now"]
        let index = try IndexDecoder.decode(Fixture.appJSON { top in
            top["rotation"] = ["start": "2026-01-01", "ids": ids]
            top["retired"] = [ids[1], ids[2]]
        })
        let now = at("2026-01-02T12:00:00Z")   // day 1: ids[1]
        XCTAssertEqual(TodaysPicture.today(index: index, now: now, calendar: utc)?.id, ids[3])
        XCTAssertEqual(TodaysPicture.timeline(index: index, from: now, count: 2, calendar: utc).map(\.pictureID), [ids[3], ids[3]])
        // Three retired in a row, wrapping round the end of the list.
        let wrap = try IndexDecoder.decode(Fixture.appJSON { top in
            top["rotation"] = ["start": "2026-01-01", "ids": ids]
            top["retired"] = [ids[3], ids[0], ids[1]]
        })
        XCTAssertEqual(TodaysPicture.today(index: wrap, now: at("2026-01-04T12:00:00Z"), calendar: utc)?.id, ids[2])
    }

    /// Lists.swift:102 `parent != nil` survived: an experiment whose essay lists no experiments gets its essay's own
    /// group; it never joins the group of experiments that belong to no essay.
    func testAnExperimentWithAParentNeverJoinsTheOrphans() throws {
        let index = try IndexDecoder.decode(Fixture.appJSON { top in
            var pieces = top["pieces"] as! [[String: Any]]
            pieces.append(["id": "orphan-x", "kind": "experiment", "url": "/x/orphan.html", "title": "Orphan", "status": "live"])
            pieces.append(["id": "child-y", "kind": "experiment", "url": "/y/child.html", "title": "Child", "status": "live", "partOf": "4"])
            top["pieces"] = pieces
        })
        let groups = ExperimentList.groups(index)
        let orphan = try XCTUnwrap(groups.first { $0.experiments.contains { $0.id == "orphan-x" } })
        let child = try XCTUnwrap(groups.first { $0.experiments.contains { $0.id == "child-y" } })
        XCTAssertNil(orphan.essay)
        XCTAssertEqual(child.essay?.id, "4")
        XCTAssertEqual(orphan.experiments.map(\.id), ["orphan-x"])
    }

    private func place(_ url: URL, progress: Double, at t: TimeInterval, inBack: Bool? = nil) -> ReadingPlace {
        if let inBack {
            return ReadingPlace(url: SiteURL.key(url), pageHash: nil, key: "00000000", path: [], quote: "", headingID: nil,
                                fraction: 0, progress: progress, inBack: inBack, savedAt: Date(timeIntervalSince1970: t))
        }
        return ReadingPlace(url: SiteURL.key(url), pageHash: nil, key: "00000000", path: [], quote: "", headingID: nil,
                            fraction: 0, progress: progress, savedAt: Date(timeIntervalSince1970: t))
    }

    /// ReadingPlace.swift:27 (inBack's default made true) survived: a place made without saying is in the body of the
    /// page, and it replaces the older place.
    func testAPlaceIsInTheBodyUnlessSaid() {
        let page = u("/did-ai-write-this/a-likely-story.html")
        XCTAssertFalse(place(page, progress: 0.2, at: 1).inBack)
        var book = PlaceBook()
        book.save(place(page, progress: 0.2, at: 1))
        book.save(place(page, progress: 0.6, at: 2))
        XCTAssertEqual(book.place(for: page)?.progress, 0.6)
        book.save(place(page, progress: 0.9, at: 3, inBack: true))
        XCTAssertEqual(book.place(for: page)?.progress, 0.6, "a place in the back leaves the saved place alone")
    }

    /// ReadingPlace.swift:131 (unknown kinds refused) survived: a piece of a kind this build does not know opens in the
    /// reader like an essay, so Continue reading offers it too.
    func testContinueReadingOffersAPieceOfAnUnknownKind() throws {
        let index = try IndexDecoder.decode(Fixture.appJSON { top in Fixture.piece(&top, "3") { $0["kind"] = "lecture" } })
        let piece = try XCTUnwrap(index.pieces.first { $0.id == "3" })
        XCTAssertEqual(piece.kind, .unknown("lecture"))
        var book = PlaceBook()
        book.save(place(piece.url, progress: 0.4, at: 10))
        let next = book.continueReading(router: LinkRouter(index: index))
        XCTAssertEqual(next?.piece.id, "3")
    }
}
