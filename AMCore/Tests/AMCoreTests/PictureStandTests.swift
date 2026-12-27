import Foundation
import XCTest
@testable import AMCore

/// Where every picture of the bundled collection stands in the viewer, on five pages, with words about as long as its own.
final class PictureStandTests: XCTestCase {
    /// The page between the close button and the advance row, without the 12 points at each side: iPhone 17 Pro, iPhone SE, an iPad
    /// Pro upright and on its side, an iPad mini.
    private let pages = ["17 Pro": (378.0, 658.0), "SE": (351.0, 527.0), "iPad": (1000.0, 1202.0), "iPad turned": (1342.0, 860.0), "mini": (720.0, 969.0)]
    private let lines = 44.0

    /// The heights of a title and a note, by the letters that go on a line.
    private func words(_ p: AMCore.Picture, _ width: Double) -> (title: Double, note: Double) {
        let column = min(width, 640), note = (p.note ?? "").count
        return ((Double(p.title.count + 2) * 8.6 / (column - 104)).rounded(.up) * 25,
                note == 0 ? 0 : (Double(note) * 7.6 / column).rounded(.up) * 24 - 4)
    }

    func testEveryPictureStandsOnOneLineAndGivesWayToItsNote() throws {
        let pictures = try IndexDecoder.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json"))).pictures.filter { $0.retired == nil }
        XCTAssertGreaterThan(pictures.count, 90)
        for (name, page) in pages {
            let stand = PictureStand(width: page.0, height: page.1)
            XCTAssertEqual(stand.middle, (page.1 - PictureStand.foot - PictureStand.row) / 2, accuracy: 1, "\(name): one line for all, the middle of the room")
            for p in pictures {
                let (title, note) = words(p, page.0), what = "\(name), \(p.title)"
                let tall = stand.tall(aspect: p.aspect, title: title, note: note, lines: lines)
                let alone = stand.tall(aspect: p.aspect, title: title, note: 0, lines: lines)
                let room = stand.roomForNote(tall: tall, title: title), foot = stand.middle + tall / 2
                XCTAssertGreaterThanOrEqual(stand.middle - tall / 2, 0, what)
                XCTAssertLessThanOrEqual(tall * p.aspect, page.0 + 0.01, what)
                XCTAssertLessThanOrEqual(foot, page.1 - PictureStand.foot - PictureStand.rows(title) - PictureStand.clear + 0.01, "\(what): clear of its title")
                XCTAssertGreaterThanOrEqual(room, min(note, lines) - 0.01, "\(what): two lines of the note show, or all of it")
                let whole = room >= note - 0.01, two = room < lines + 0.01
                XCTAssertTrue(whole || two || tall <= alone * PictureStand.keep + 0.01, "\(what): it gives way before its note scrolls")
                XCTAssertTrue(two || tall >= alone * PictureStand.keep - 0.01, "\(what): it gives up no more than that for a note")
                XCTAssertTrue(tall > alone - 0.01 || room < max(note, lines) + 0.01, "\(what): and no more than its note needs")
                // What the reader sees of the note: all of it where the page has the points for it, or else whole lines alone.
                let window = stand.window(tall: tall, title: title, note: note, line: 20, gap: 4)
                let words = page.1 - PictureStand.foot - (max(PictureStand.row, title) + title) / 2
                let foot2 = page.1 - PictureStand.foot - max(PictureStand.row, title) - window.foot
                if note > 0 {
                    XCTAssertGreaterThanOrEqual(words - foot2, PictureStand.least - 0.01, "\(what): the note ends over the title's words")
                    XCTAssertGreaterThanOrEqual(foot2 - window.height - foot, PictureStand.least - 0.01, "\(what): and begins under the picture")
                    XCTAssertEqual(window.height < note, words - foot < note + 2 * PictureStand.least - 0.01, "\(what): it is cut only where it cannot fit")
                    let lines = (window.height + 4) / 24
                    XCTAssertEqual(lines, lines.rounded(), accuracy: 0.001, "\(what): no half line shows")
                    XCTAssertTrue(window.height > note - 0.01 || words - foot - window.height < 24 + 2 * PictureStand.least, "\(what): one line more would not fit")
                }
                XCTAssertTrue(alone * p.aspect > page.0 - 0.01 || alone > stand.room - 80, "\(what): without a note it has the whole width or height")
            }
        }
    }

    /// An iPhone 17 Pro, "Eight Hundred Years on One Stone", with the heights measured there: five lines of 126 points and a title in two
    /// lines had 118 points, and the fifth line, one word, was cut in half (Duet's sixth walk).
    func testAWordTooManyTakesTheClearPointsRoundIt() {
        let stand = PictureStand(width: 378, height: 658), title = 55.0, note = 126.0
        let tall = stand.tall(aspect: 1, title: title, note: note, lines: 48), room = stand.roomForNote(tall: tall, title: title)
        XCTAssertEqual(room, 118, accuracy: 1.5)
        let window = stand.window(tall: tall, title: title, note: note, line: 22, gap: 4)
        XCTAssertEqual(window.height, note, "all of it shows")
        XCTAssertGreaterThanOrEqual(window.foot, PictureStand.least, "and it ends over the title")
        let six = stand.window(tall: tall, title: title, note: 152, line: 22, gap: 4)
        XCTAssertEqual(six.height, 126, "a line more shows five whole ones, and the rest scrolls")
        let short = stand.window(tall: tall, title: title, note: 48, line: 22, gap: 4)
        XCTAssertEqual(short.height, 48)
        XCTAssertEqual(short.foot, 8, "a short one stands where it stood")
    }

    func testAtTheLargestTextTheWordsHaveTheLowerHalf() {
        let stand = PictureStand(width: 351, height: 527, halves: true)
        XCTAssertEqual(stand.room, 263)
        XCTAssertEqual(stand.tall(aspect: 1, title: 200, note: 900, lines: 150), 263)
        XCTAssertEqual(stand.tall(aspect: 2, title: 0, note: 0, lines: 150), 175.5)
    }

    /// The owner, 26 December 2026: half of what it was.
    func testTheNameOnAPictureIsHalfOfWhatItWas() { XCTAssertEqual(PictureStand.markSize, 10.5 / 2) }
}
