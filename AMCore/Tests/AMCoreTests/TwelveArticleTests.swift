import Foundation
import XCTest
@testable import AMCore

final class TwelveArticleTests: XCTestCase {
    func testStarterOrderAndIdentity() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Starter")
        func data(_ name: String) throws -> Data { try Data(contentsOf: root.appendingPathComponent(name)) }
        let index = try IndexDecoder.decode(data("app.json"))
        let cards = HomeList.cards(index)
        let art = try HomeArt.decode(data("home-art.json"))
        let search = try XCTUnwrap(JSONSerialization.jsonObject(with: data("search-index.json")) as? [String: Any])
        let rows = try XCTUnwrap(search["pieces"] as? [[String: Any]])
        XCTAssertEqual(cards.map(\.id), ["1","2a","2b","3","4","5","6a","6b","7","8","9","10"])
        XCTAssertEqual(cards.map(\.number), (1...12).map { String($0) })
        XCTAssertEqual(cards.compactMap { $0.piece.project }, cards.map(\.number))
        XCTAssertEqual(art.cards.map(\.address), cards.map { $0.piece.url })
        XCTAssertEqual(art.cards.map(\.number), Array(1...12))
        XCTAssertEqual(rows.filter { $0["k"] as? String == "essay" }.compactMap { $0["n"] as? String }, cards.map(\.number))
        XCTAssertEqual(index.pieces.filter { $0.kind == .experiment && $0.partOf == "2a" }.count, 5)
    }
}
