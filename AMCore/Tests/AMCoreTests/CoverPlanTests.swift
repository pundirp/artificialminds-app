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
}
