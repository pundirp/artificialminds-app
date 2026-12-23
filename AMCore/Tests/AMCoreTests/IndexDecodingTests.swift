import XCTest
@testable import AMCore

final class IndexDecodingTests: XCTestCase {
    func testRealIndexDecodes() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON)
        XCTAssertEqual(i.schema, 1)
        XCTAssertEqual(i.pieces.count, 17)
        XCTAssertEqual(i.pictures.count, 99)
        XCTAssertEqual(i.moved.count, 4)
        XCTAssertTrue(i.warnings.isEmpty, "\(i.warnings)")
        XCTAssertEqual(i.pieces.filter { $0.kind == .essay }.count, 11)
        XCTAssertEqual(i.pieces.filter { $0.kind == .experiment }.count, 5)
        let law = i.pieces.first { $0.id == "2b" }!
        XCTAssertEqual(law.date, PieceDate("2026-12-02"))
        XCTAssertEqual(law.date?.precision, .day)
        XCTAssertEqual(law.partOf, "2")
        XCTAssertEqual(law.status, .live)
        XCTAssertFalse(law.chapters.isEmpty)
        let feel = i.pieces.first { $0.id == "2a" }!
        XCTAssertEqual(feel.date?.precision, .month)
        XCTAssertEqual(feel.experiments.count, 5)
        let gallery = i.pieces.first { $0.kind == .gallery }!
        XCTAssertEqual(gallery.companion?.url.absoluteString, "https://artificial-minds.org/stillpoint/collection.html")
        let pic = i.pictures[0]
        XCTAssertEqual(pic.sizes.keys.sorted(), [600, 1200])
        XCTAssertEqual(pic.smallFile, pic.sizes[600])
        XCTAssertNil(i.rotation, "schema 1 has no rotation yet")
    }

    func testUnknownFieldsAndKindsAreIgnored() throws {
        let data = Fixture.appJSON { top in
            top["somethingNew"] = ["a": 1]
            top["home"] = ["heading": "Heading", "intro": ["One.", "Two."], "extra": true]
            Fixture.piece(&top, "10") { p in
                p["kind"] = "podcast"
                p["motion"] = "lenses"
                p["chapters"] = "not a list"
                p["card"] = ["url": 42]
                p["textMax"] = 3.5
            }
        }
        let i = try IndexDecoder.decode(data)
        let p = i.pieces.first { $0.id == "10" }!
        XCTAssertEqual(p.kind, .unknown("podcast"))
        XCTAssertEqual(p.chapters, [])
        XCTAssertNil(p.card, "a malformed card is dropped, the piece is kept")
        XCTAssertNotNil(p.listPicture, "an unknown kind falls back to the share picture")
        XCTAssertEqual(p.textMax, 2.0, "textMax is clamped to 2.00")
        XCTAssertEqual(i.home?.heading, "Heading")
        XCTAssertEqual(LinkRouter(index: i).route(p.url), .reader(pieceID: "10", fragment: nil))
    }

    func testNewerMajorSchemaIsRefusedAndMinorStepRead() {
        XCTAssertThrowsError(try IndexDecoder.decode(Fixture.appJSON { $0["schema"] = 2 })) {
            XCTAssertEqual($0 as? IndexError, .unsupportedSchema(2))
        }
        XCTAssertThrowsError(try IndexDecoder.decode(Fixture.appJSON { $0["schema"] = "2.0" })) {
            XCTAssertEqual($0 as? IndexError, .unsupportedSchema(2))
        }
        XCTAssertNoThrow(try IndexDecoder.decode(Fixture.appJSON { $0["schema"] = "1.4" }))
        XCTAssertNoThrow(try IndexDecoder.decode(Fixture.appJSON { $0["schema"] = 1.1 }))
        XCTAssertThrowsError(try IndexDecoder.decode(Fixture.appJSON { $0.removeValue(forKey: "schema") })) {
            XCTAssertEqual($0 as? IndexError, .missingSchema)
        }
    }

    func testBrokenFilesAreRefused() {
        XCTAssertThrowsError(try IndexDecoder.decode(Data("{\"schema\":1,\"pieces\":[".utf8))) {
            XCTAssertEqual($0 as? IndexError, .notJSON)
        }
        XCTAssertThrowsError(try IndexDecoder.decode(Data("[1,2]".utf8)))
        XCTAssertThrowsError(try IndexDecoder.decode(Fixture.appJSON { $0["pieces"] = [] })) {
            XCTAssertEqual($0 as? IndexError, .noLivePieces)
        }
        XCTAssertThrowsError(try IndexDecoder.decode(Fixture.appJSON { $0["site"] = "https://example.com/" })) {
            XCTAssertEqual($0 as? IndexError, .wrongSite("https://example.com/"))
        }
        XCTAssertThrowsError(try IndexDecoder.decode(Fixture.appJSON { top in
            Fixture.piece(&top, "3") { $0["id"] = "4" }
        })) { XCTAssertEqual($0 as? IndexError, .duplicatePieceID("4")) }
    }

    func testPiecesWithoutWhatTheyNeedAreSkippedNotFatal() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { top in
            Fixture.piece(&top, "3") { $0.removeValue(forKey: "title") }
            Fixture.piece(&top, "4") { $0["url"] = "https://evil.example/a-likely-story.html" }
            Fixture.piece(&top, "5") { $0.removeValue(forKey: "date") }
        })
        XCTAssertEqual(i.pieces.count, 15)
        XCTAssertEqual(i.warnings.count, 2)
        XCTAssertNil(i.pieces.first { $0.id == "5" }?.date, "undated pieces stay, listed last")
    }

    func testStatusHeldWithdrawnAndUnknown() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { top in
            Fixture.piece(&top, "3") { $0["status"] = "held" }
            Fixture.piece(&top, "4") { $0["status"] = "withdrawn" }
            Fixture.piece(&top, "5") { $0["status"] = "draft" }
        })
        XCTAssertEqual(i.pieces.first { $0.id == "3" }?.status, .held)
        XCTAssertEqual(i.pieces.first { $0.id == "4" }?.status, .withdrawn)
        XCTAssertEqual(i.pieces.first { $0.id == "5" }?.status, .unknown("draft"))
        XCTAssertFalse(PieceStatus.unknown("draft").isShown)
        let cards = HomeList.cards(i).map(\.piece.id)
        XCTAssertFalse(cards.contains("3")); XCTAssertFalse(cards.contains("4")); XCTAssertFalse(cards.contains("5"))
    }

    func testFutureFieldsAreRead() throws {
        let hash = String(repeating: "a", count: 64)
        let i = try IndexDecoder.decode(Fixture.appJSON { top in
            top["rotation"] = ["start": "2026-01-01", "ids": ["resting", "nope"]]
            top["retired"] = ["old-one", ["id": "older", "retired": "2026-11-01"]]
            Fixture.piece(&top, "10") { p in
                p["files"] = [["url": "lora-fine-tuning/x.webp", "hash": hash, "bytes": 10], ["url": "https://cdn.example/x.js"]]
                p["text"] = ["url": "lora-fine-tuning/text.txt", "hash": hash]
                p["textMax"] = 1.35
                p["minutes"] = 16
            }
            Fixture.piece(&top, "9") { $0["minutes"] = 0 }
        })
        XCTAssertEqual(i.rotation?.ids, ["resting", "nope"])
        XCTAssertEqual(i.warnings, ["rotation: 1 ids name no picture"])
        XCTAssertEqual(i.retired.map(\.id), ["old-one", "older"])
        let p = i.pieces.first { $0.id == "10" }!
        XCTAssertEqual(p.files.count, 1, "a file on another host is never listed")
        XCTAssertEqual(p.files[0].url.absoluteString, "https://artificial-minds.org/lora-fine-tuning/x.webp")
        XCTAssertEqual(p.text?.hash, hash)
        XCTAssertEqual(p.textCeiling, 1.35)
        XCTAssertEqual(p.minutes, 16)
        XCTAssertNil(i.pieces.first { $0.id == "9" }!.minutes, "no essay takes no time")
        XCTAssertNil(i.pieces.first { $0.id == "8" }!.minutes, "absent until the website publishes it")
    }

    func testDates() {
        XCTAssertEqual(PieceDate("2026")?.precision, .year)
        XCTAssertEqual(PieceDate("2026-09")?.description, "2026-09")
        XCTAssertEqual(PieceDate("2026-12-09T07:34:26Z")?.description, "2026-12-09")
        XCTAssertNil(PieceDate("Undefined"))
        XCTAssertNil(PieceDate("2026-13"))
        XCTAssertTrue(PieceDate("2026-09")! < PieceDate("2026-09-15")!)
    }
}
