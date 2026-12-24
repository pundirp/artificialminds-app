import XCTest
@testable import AMCore

/// No picture that the widget hands to the system may be over the system's limit, or the whole week stays a grey square,
/// as it did on iPhone SE and iPad mini (Duet's fifth walk, 24 December 2026).
final class WidgetPictureTests: XCTestCase {
    /// The widget's sizes in points on the two smallest screens, and the limit in pixels that the system wrote in its own
    /// log when it was handed a picture far too large (simulators with iOS 27.3, run 51590553235). They are measured, and
    /// not worked out by the rule. The log did not name the large one's limit on iPhone SE: the medium one's stands in.
    static let limitOnSE = 375_161.6, limitOnMini = 349_905.6
    static let widgets: [(name: String, w: Double, h: Double, limit: Double)] = [
        ("small on iPad mini", 141, 141, limitOnMini),
        ("medium on iPad mini", 305.5, 141, 758_128.8),
        ("large on iPad mini", 305.5, 305.5, 1_642_612.4),
        ("small on iPhone SE", 146, 146, limitOnSE),
        ("medium on iPhone SE", 319, 146, 819_702.4),
        ("large on iPhone SE", 319, 318, 819_702.4),
    ]

    /// Every bundled picture: the small copy as its file is, and the original that stands in when no small copy is kept.
    private func bundled() throws -> [(id: String, w: Int, h: Int)] {
        let starter = StarterTests.starter
        let index = try IndexDecoder.decode(Data(contentsOf: starter.appendingPathComponent("app.json")))
        let manifest = try JSONSerialization.jsonObject(with: Data(contentsOf: starter.appendingPathComponent("files/manifest.json"))) as? [String: Any]
        let files = try XCTUnwrap(manifest?["files"] as? [String: String])
        var out: [(String, Int, Int)] = []
        for p in index.pictures {
            let name = try XCTUnwrap(files[p.smallFile.absoluteString], "\(p.id) has no small copy in the bundle")
            let size = try XCTUnwrap(BundledDataTests.jpegSize(Data(contentsOf: starter.appendingPathComponent("files/" + name))), p.id)
            out.append((p.id, size.0, size.1))
            out.append((p.id + ", original", Int(p.width), Int(p.height)))
        }
        XCTAssertGreaterThanOrEqual(out.count, 2 * 99, "every picture of the gallery was looked at")
        return out
    }

    /// The size the widget's picture has after it is cut down, with each side rounded up: the worst case.
    private func cut(_ w: Int, _ h: Int, _ side: Int) -> (w: Int, h: Int) {
        let k = min(1, Double(side) / Double(max(w, h)))
        return (Int((Double(w) * k).rounded(.up)), Int((Double(h) * k).rounded(.up)))
    }

    func testEveryPictureStaysUnderTheLimitInEveryWidget() throws {
        for p in try bundled() {
            for box in Self.widgets {
                let side = WidgetPicture.longSide(pictureWidth: p.w, pictureHeight: p.h, boxWidth: box.w, boxHeight: box.h)
                let c = cut(p.w, p.h, side)
                XCTAssertLessThan(Double(c.w * c.h), box.limit, "\(p.id), \(p.w) x \(p.h), in the \(box.name) widget comes to \(c.w) x \(c.h)")
                XCTAssertLessThanOrEqual(c.w * c.h, 495_000, "\(p.id) needs more memory than a week of pictures may take")
            }
        }
    }

    /// Shapes that no picture has yet, and a size that the system did not name.
    func testAnyShapeAndAnUnknownSizeStayUnderTheSmallestLimit() {
        for (w, h) in [(4000, 5000), (5000, 4000), (9000, 900), (900, 9000), (3000, 3000), (600, 750), (560, 700)] {
            for box in [(0.0, 0.0), (141.0, 141.0), (120.0, 120.0)] {
                let c = cut(w, h, WidgetPicture.longSide(pictureWidth: w, pictureHeight: h, boxWidth: box.0, boxHeight: box.1))
                XCTAssertLessThan(Double(c.w * c.h), Self.limitOnMini, "\(w) x \(h)")
                XCTAssertGreaterThan(c.w * c.h, 200_000, "\(w) x \(h) is cut more than it must be")
            }
        }
    }

    /// The cut costs no sharpness: a picture has a pixel for each one the screen shows, or all that its file has. A large
    /// original that stands in for a missing small copy may have fewer, when it uses all that the memory allows.
    func testTheCutStaysSharp() throws {
        for p in try bundled() {
            for box in Self.widgets {
                let side = WidgetPicture.longSide(pictureWidth: p.w, pictureHeight: p.h, boxWidth: box.w, boxHeight: box.h)
                let c = cut(p.w, p.h, side)
                let fill: Bool
                if case .fill = WidgetFit.fit(pictureWidth: Double(p.w), pictureHeight: Double(p.h), boxWidth: box.w, boxHeight: box.h) { fill = true } else { fill = false }
                let across = box.w * 2 / Double(p.w), down = box.h * 2 / Double(p.h)
                let needed = (fill ? max(across, down) : min(across, down)) * Double(p.w)
                if p.id.hasSuffix(", original"), Double(c.w * c.h) > 0.98 * WidgetPicture.most { continue }
                XCTAssertGreaterThanOrEqual(Double(c.w) + 1, min(needed, Double(p.w)), "\(p.id) in the \(box.name) widget")
            }
        }
    }

    /// The picture that emptied the widget, 560 x 700, on each day of a week in turn: the other six days show their own.
    func testOneBadPictureLeavesTheOtherSixDays() {
        let days = Array(0..<7)
        for bad in days {
            for unreadable in [true, false] {
                let week = WidgetPicture.week(days, boxWidth: 146, boxHeight: 146) { d -> WidgetPicture.Read<Int>? in
                    if d == bad { return unreadable ? nil : .init(d, width: 560, height: 700) }
                    return .init(d, width: 500, height: 625)
                }
                XCTAssertEqual(week.count, 7)
                for d in days where d != bad { XCTAssertEqual(week[d], d, "day \(d), with day \(bad) bad") }
                XCTAssertEqual(week[bad], bad == 0 ? nil : bad - 1, "the bad day keeps the picture before it")
            }
        }
    }

    func testAPictureOverTheMeasuredLimitIsNeverHandedOver() {
        XCTAssertFalse(WidgetPicture.isAccepted(pixelWidth: 560, pixelHeight: 700, boxWidth: 146, boxHeight: 146))
        XCTAssertFalse(WidgetPicture.isAccepted(pixelWidth: 560, pixelHeight: 700, boxWidth: 141, boxHeight: 141))
        XCTAssertFalse(WidgetPicture.isAccepted(pixelWidth: 0, pixelHeight: 0, boxWidth: 141, boxHeight: 141))
        XCTAssertTrue(WidgetPicture.isAccepted(pixelWidth: 500, pixelHeight: 625, boxWidth: 141, boxHeight: 141))
    }
}
