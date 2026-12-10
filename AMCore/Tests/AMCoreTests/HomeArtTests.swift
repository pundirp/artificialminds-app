import XCTest
@testable import AMCore

final class HomeArtTests: XCTestCase {
    func testDecodesTheStandIn() throws {
        let a = try HomeArt.decode(Fixture.data("home-art.json"))
        XCTAssertEqual(a.cards.count, 10)
        XCTAssertEqual(a.cards[0].kind, .mosaic)
        XCTAssertEqual(a.cards[0].pics.count, 6)
        XCTAssertEqual(a.cards[0].frames.count, 6)
        XCTAssertEqual(a.cards[0].closed, ["Still Point Gallery"])
        XCTAssertEqual(a.cards[3].kind, .layers)
        XCTAssertEqual(a.cards[4].kind, .pair)
        XCTAssertNotNil(a.cards[2].frame?.bclip)
        // Every Home card in the index finds its art by address.
        for c in HomeList.cards(Fixture.index) {
            XCTAssertNotNil(a.card(for: c.piece.url), c.piece.title)
        }
        let lines = a.lines(for: URL(string: "https://artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html")!)
        XCTAssertEqual(lines?.map(\.text), ["Same Camera, New Lens", "LoRA Fine\u{2011}Tuning"])
        XCTAssertEqual(lines?.last?.keepTogether, true)
        XCTAssertEqual(a.bandHeight(width: 402), 69.948, accuracy: 0.001)
    }

    /// The slices crop exactly as the website's frameB does (vectors from tools/slice-vectors.mjs).
    func testSlicesMatchTheWebsite() throws {
        let a = try HomeArt.decode(Fixture.data("home-art.json"))
        let vectors = try JSONSerialization.jsonObject(with: Fixture.data("slice-vectors.json")) as! [[String: Any]]
        XCTAssertGreaterThan(vectors.count, 40)
        for v in vectors {
            let n = v["n"] as! Int, w = v["w"] as! Double, h = v["h"] as! Double
            let card = a.cards.first { $0.number == n }!
            let p: SlicePlacement?
            if let i = v["cell"] as? Int { p = SliceFrame.cell(card, index: i, w: w, h: h) } else { p = SliceFrame.single(card, w: w, h: h) }
            XCTAssertEqual(p!.scale, v["s"] as! Double, accuracy: 1e-9, "card \(n)")
            XCTAssertEqual(p!.x, v["x"] as! Double, accuracy: 1e-6, "card \(n)")
            XCTAssertEqual(p!.y, v["y"] as! Double, accuracy: 1e-6, "card \(n)")
        }
    }
}
