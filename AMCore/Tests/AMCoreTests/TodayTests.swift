import XCTest
@testable import AMCore

final class TodayTests: XCTestCase {
    struct Vectors: Decodable {
        struct Case: Decodable { let date: String; let id: String; let title: String }
        let shuffledIds: [String]
        let cases: [Case]
    }

    /// The stand-in rule equals the mock's JavaScript bit for bit (vectors made by tools/today-vectors.mjs).
    func testMatchesTheMock() {
        let v = Fixture.json("today-vectors.json", as: Vectors.self)
        let index = Fixture.index
        let r = TodaysPicture.rotation(for: index)!
        XCTAssertEqual(r.ids, v.shuffledIds)
        for c in v.cases {
            XCTAssertEqual(TodaysPicture.id(on: PieceDate(c.date)!, rotation: r), c.id, c.date)
        }
        // The outside notes: "By the mock's rule today, 8 December 2026, is picture 52 'Another Hour Inside'."
        XCTAssertEqual(index.pictures.first { $0.id == TodaysPicture.id(on: PieceDate("2026-12-08")!, rotation: r) }?.title,
                       "Another Hour Inside")
    }

    func testPublishedRotationWinsAndDayChangesAtLocalMidnight() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { $0["rotation"] = ["start": "2026-12-01", "ids": ["resting", "eight-hundred-years-on-one-stone"]] })
        // 2026-12-09 23:30 in Kiritimati (UTC+14) is 2026-12-09 09:30 UTC.
        var kiritimati = Calendar(identifier: .gregorian)
        kiritimati.timeZone = TimeZone(identifier: "Pacific/Kiritimati")!
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let now = ISO8601DateFormatter().date(from: "2026-12-09T09:30:00Z")!
        XCTAssertEqual(TodaysPicture.localDay(now, calendar: kiritimati).description, "2026-12-09")
        let later = now.addingTimeInterval(3600)   // past midnight in Kiritimati, still morning in UTC
        XCTAssertEqual(TodaysPicture.localDay(later, calendar: kiritimati).description, "2026-12-10")
        XCTAssertEqual(TodaysPicture.localDay(later, calendar: utc).description, "2026-12-09")
        XCTAssertNotEqual(TodaysPicture.today(index: i, now: later, calendar: kiritimati)?.id,
                          TodaysPicture.today(index: i, now: later, calendar: utc)?.id)
    }

    func testTimelineIsSevenLocalMidnightsAcrossDaylightSaving() {
        var ny = Calendar(identifier: .gregorian)
        ny.timeZone = TimeZone(identifier: "America/New_York")!
        let now = ISO8601DateFormatter().date(from: "2027-03-12T15:00:00Z")!   // clocks change on 14 March
        let t = TodaysPicture.timeline(index: Fixture.index, from: now, count: 7, calendar: ny)
        XCTAssertEqual(t.count, 7)
        XCTAssertEqual(t[0].date, now)
        XCTAssertEqual(t.map(\.day.description), ["2027-03-12", "2027-03-13", "2027-03-14", "2027-03-15", "2027-03-16", "2027-03-17", "2027-03-18"])
        for e in t.dropFirst() {
            let c = ny.dateComponents([.hour, .minute], from: e.date)
            XCTAssertEqual(c.hour, 0); XCTAssertEqual(c.minute, 0)
        }
        XCTAssertEqual(Set(t.map(\.pictureID)).count, 7)
    }

    /// A picture without a poster (it came with a new list, before the build that brings its posters) gives way to the next one in the
    /// order that has one, in the app and in the widget alike, and the other days stay as they are. With no poster at all the day keeps its picture.
    func testAPictureWithoutAPosterGivesWayToTheNext() throws {
        let index = Fixture.index, r = try XCTUnwrap(TodaysPicture.rotation(for: index))
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let all = Set(r.ids), n = r.ids.count
        for at in [0, 5, n - 1] {                // the last one of the order goes round to the first
            let day = Date(timeIntervalSince1970: Double(TodaysPicture.dayNumber(r.start) + at) * 86400 + 3600)
            for gone in [1, 2] {
                let posters = all.subtracting((0..<gone).map { r.ids[(at + $0) % n] })
                XCTAssertEqual(TodaysPicture.today(index: index, now: day, calendar: utc, posters: posters)?.id, r.ids[(at + gone) % n])
                let week = TodaysPicture.timeline(index: index, from: day, count: 7, calendar: utc, posters: posters).map(\.pictureID)
                XCTAssertEqual(week, (0..<7).map { r.ids[(at + max($0, gone)) % n] }, "\(gone) without posters from place \(at)")
            }
        }
        for posters in [nil, [], ["a-picture-of-another-list"]] as [Set<String>?] {
            XCTAssertEqual(TodaysPicture.today(index: index, now: utc.startOfDay(for: Date(timeIntervalSince1970: Double(TodaysPicture.dayNumber(r.start)) * 86400)),
                                               calendar: utc, posters: posters)?.id, r.ids[0])
        }
    }

    func testDayNumbers() {
        XCTAssertEqual(TodaysPicture.dayNumber(PieceDate(year: 1970, month: 1, day: 1)), 0)
        XCTAssertEqual(TodaysPicture.dayNumber(PieceDate(year: 2026, month: 1, day: 1)), 20454)
        XCTAssertEqual(TodaysPicture.dayNumber(PieceDate(year: 2028, month: 3, day: 1)) - TodaysPicture.dayNumber(PieceDate(year: 2028, month: 2, day: 28)), 2)
    }
}
