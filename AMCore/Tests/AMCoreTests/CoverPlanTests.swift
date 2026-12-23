import XCTest
@testable import AMCore

final class CoverPlanTests: XCTestCase {
    let law = URL(string: "https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html")!

    func testMeasuredWidthIsExact() throws {
        let plan = try CoverPlan.decode(Fixture.data("covers.json"))
        let p = try XCTUnwrap(plan.placement(for: law, width: 390))
        XCTAssertEqual(p.title.first?.box, CoverPlan.Box(x: 16, y: 317, w: 358, h: 77.8))
        XCTAssertEqual(p.title.first!.fontSize, 36.04, accuracy: 0.001)
        XCTAssertEqual(p.picture, CoverPlan.Box(x: 16, y: 51, w: 358, h: 238.5))
        XCTAssertEqual(p.pictureURL?.lastPathComponent, "hero-cutter-white-740.webp")
    }

    func testBetweenWidthsMixes() throws {
        let plan = try CoverPlan.decode(Fixture.data("covers.json"))
        let a = try XCTUnwrap(plan.placement(for: law, width: 390)), b = try XCTUnwrap(plan.placement(for: law, width: 398))
        let m = try XCTUnwrap(plan.placement(for: law, width: 394))
        XCTAssertEqual(m.picture!.w, (a.picture!.w + b.picture!.w) / 2, accuracy: 0.01)
        XCTAssertNil(plan.placement(for: law, width: 2000))
        XCTAssertNil(plan.placement(for: URL(string: "https://artificial-minds.org/nothing.html")!, width: 400))
    }

    /// Past the widest one-column sample the reader's sheet only moves to the middle, and its title stays under its picture.
    /// The numbers are How Attention Works in a Transformer's own (Starter/covers.json).
    func testReaderKeepsOneColumnPastTheSamples() throws {
        let page = URL(string: "https://artificial-minds.org/a.html")!, wide = URL(string: "https://artificial-minds.org/b.html")!
        let json = """
        {"pages": {"https://artificial-minds.org/a.html": {"title": "A", "at": [
          {"fw": 820, "ti": [[87, 492.2, 646, 92, 42.6, 46.1]], "p": [87, 30.8, 646, 430.6], "ls": 0, "al": "l"},
          {"fw": 834, "ti": [[94, 492.2, 646, 94, 43.4, 46.8]], "p": [94, 30.8, 646, 430.6], "ls": 0, "al": "l"},
          {"fw": 1024, "ti": [[72.6, 647.3, 760, 115, 53.2, 57.5]], "p": [72.6, 30.8, 878.8, 585.8], "ls": 0, "al": "l"},
          {"fw": 1180, "ti": [[150.6, 647.3, 760, 130, 60, 64.8]], "p": [150.6, 30.8, 878.8, 585.8], "ls": 0, "al": "l"}]},
         "https://artificial-minds.org/b.html": {"title": "B", "at": [
          {"fw": 820, "ti": [[16, 9.5, 788, 32, 27, 32.4]]}, {"fw": 834, "ti": [[16, 9.5, 802, 32, 27, 32.4]]},
          {"fw": 1180, "ti": [[16, 9.5, 1148, 32, 27, 32.4]]}]}}}
        """
        let plan = try CoverPlan.decode(Data(json.utf8))
        for width in [960.0, 1056, 1376] {
            let p = try XCTUnwrap(plan.readerPlacement(for: page, width: width))
            XCTAssertEqual(p.title[0].box.x, 94 + (width - 834) / 2, accuracy: 0.01)
            XCTAssertEqual(p.title[0].box.y, 492.2, accuracy: 0.01)
            XCTAssertEqual(p.title[0].fontSize, min(60, 43.4 * width / 834), accuracy: 0.1)
            let picture = try XCTUnwrap(p.picture)
            XCTAssertLessThanOrEqual(picture.y + picture.h, p.title[0].box.y, "the title is clear of the picture")
        }
        XCTAssertEqual(plan.readerPlacement(for: page, width: 827), plan.placement(for: page, width: 827))
        XCTAssertEqual(plan.readerPlacement(for: wide, width: 1000), plan.placement(for: wide, width: 1000))
    }

    /// A page with two drawings (A Talking Machine of Your Own), one whose title is two blocks and one whose lines are not
    /// balanced.
    func testSecondPictureTitleBlocksAndWrap() throws {
        let page = URL(string: "https://artificial-minds.org/a.html")!, other = URL(string: "https://artificial-minds.org/b.html")!
        let json = """
        {"pages": {"https://artificial-minds.org/a.html": {"title": "One\\nTwo", "wrap": "n", "at": [
          {"fw": 820, "ti": [[87, 400, 646, 40, 40, 44]], "p": [87, 50, 300, 300], "src": "https://artificial-minds.org/1.webp",
           "more": [{"p": [433, 50, 300, 300], "src": "https://artificial-minds.org/2.webp"}, {"p": [1, 2]}, 7], "soft": {"edges": [[37, 58], [1]], "foot": [[0, 0.85], [0.32, 0]]}},
          {"fw": 834, "ti": [[94, 400, 646, 40, 40, 44]], "p": [94, 50, 300, 300], "src": "https://artificial-minds.org/1.webp",
           "more": [{"p": [440, 50, 300, 300], "src": "https://artificial-minds.org/2.webp"}]}]},
         "https://artificial-minds.org/b.html": {"title": "B", "at": [{"fw": 820, "ti": [[16, 9.5, 788, 32, 27, 32.4]]}]}}}
        """
        let plan = try CoverPlan.decode(Data(json.utf8))
        XCTAssertEqual(plan.coverTitle(for: page), "One\nTwo")
        XCTAssertEqual(plan.title(for: page), "One Two")
        let mixed = try XCTUnwrap(plan.placement(for: page, width: 827))
        XCTAssertEqual(mixed.more, [CoverPlan.Picture(box: .init(x: 436.5, y: 50, w: 300, h: 300), url: URL(string: "https://artificial-minds.org/2.webp")!)])
        XCTAssertFalse(mixed.title[0].balanced)
        XCTAssertNil(mixed.soft)
        XCTAssertEqual(plan.placement(for: page, width: 822)?.soft,
                       CoverPlan.Soft(edges: [.init(spread: 37, blur: 58)], foot: [.init(at: 0, paper: 0.85), .init(at: 0.32, paper: 0)]))
        let wide = try XCTUnwrap(plan.readerPlacement(for: page, width: 1034))
        XCTAssertEqual(wide.more.first?.box.x, 540)
        let plain = try XCTUnwrap(plan.placement(for: other, width: 820))
        XCTAssertTrue(plain.title[0].balanced && plain.more.isEmpty)
    }
}
