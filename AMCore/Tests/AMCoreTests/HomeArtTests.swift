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
        // The historical mock predates the two standalone cards.
        XCTAssertEqual(a.cards.count, HomeList.cards(Fixture.index).filter { a.card(for: $0.piece.url) != nil }.count)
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

    func testShippingCropsAndPointerEndpoints() throws {
        let file = StarterTests.starter.appendingPathComponent("home-art.json")
        let cards = try HomeArt.decode(Data(contentsOf: file)).cards
        XCTAssertEqual(cards.map(\.number), Array(1...12))
        for card in cards {
            let cells = card.kind == .mosaic ? 6 : 1
            for i in 0..<cells {
                let rest = try XCTUnwrap(SliceFrame.book(card, index: i, w: 62, h: 240 / Double(cells)))
                let out = try XCTUnwrap(SliceFrame.book(card, index: i, w: 62, h: 240 / Double(cells), hover: true))
                XCTAssertTrue(out.x.isFinite && out.y.isFinite)
                XCTAssertGreaterThanOrEqual(out.width, 62 - 1e-8)
                XCTAssertLessThanOrEqual(out.scale, rest.scale)
                if cells == 6 {
                    XCTAssertEqual(out.scale * 1.3, rest.scale, accuracy: 1e-8)
                    let tile = try XCTUnwrap(SliceFrame.cell(card, index: i, w: 32, h: 68, hover: true))
                    XCTAssertGreaterThanOrEqual(tile.width, 32 - 1e-8)
                    XCTAssertGreaterThanOrEqual(tile.height, 68 - 1e-8)
                }
            }
        }
        // Law and Attention once shipped without their subject boxes.
        let law = try XCTUnwrap(cards.first { $0.number == 3 })
        let attention = try XCTUnwrap(cards.first { $0.number == 8 })
        XCTAssertEqual(law.frame?.ss, [0, 0.02, 1, 0.754])
        XCTAssertEqual(attention.frame?.ss, [0.06, 0.02, 0.826, 0.62])
        let lawOut = try XCTUnwrap(SliceFrame.book(law, w: 62, h: 400, hover: true))
        XCTAssertEqual(lawOut.width, 62 / 0.14 * 0.4235, accuracy: 1e-6)
        let toddler = try XCTUnwrap(cards.first { $0.number == 4 })
        let band = try XCTUnwrap(SliceFrame.single(toddler, w: 136, h: 70))
        let out = try XCTUnwrap(SliceFrame.single(toddler, w: 136, h: 70, hover: true))
        XCTAssertEqual(out.scale, band.scale * 0.706, accuracy: 1e-8)
        XCTAssertLessThanOrEqual(out.x + out.width * 0.053, 1e-6)
        XCTAssertGreaterThanOrEqual(out.x + out.width * 0.535, 136 - 1e-6)
    }
}
