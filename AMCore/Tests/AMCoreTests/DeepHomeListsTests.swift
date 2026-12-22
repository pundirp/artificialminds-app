import Foundation
import XCTest
@testable import AMCore
import struct AMCore.Picture

// Deep tests for Home, Today's picture and the widget: property tests over seeded generated inputs.
// Every generator here is seeded, so a failure repeats; a failing property prints one line starting "DEEP ".

/// SplitMix64: small, fast and seeded.
struct DHLRandom {
    var state: UInt64
    init(_ seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> Double { Double(next() >> 11) / 9_007_199_254_740_992.0 }
    mutating func int(_ r: ClosedRange<Int>) -> Int { r.lowerBound + Int(next() % UInt64(r.upperBound - r.lowerBound + 1)) }
    mutating func double(_ a: Double, _ b: Double) -> Double { a + unit() * (b - a) }
    mutating func chance(_ p: Double) -> Bool { unit() < p }
    mutating func pick<T>(_ a: [T]) -> T { a[int(0...(a.count - 1))] }
    mutating func logUniform(_ a: Double, _ b: Double) -> Double { exp(double(log(a), log(b))) }
}

let dhlSite = URL(string: "https://artificial-minds.org/")!
let dhlFixtureIndex: ContentIndex = Fixture.index

func dhlPicture(_ id: String, _ w: Int, _ h: Int, retired: PieceDate? = nil, withURL: Bool = true,
                focus: Picture.Focus? = nil) -> Picture {
    Picture(id: id, title: "Picture \(id)", file: URL(string: "https://artificial-minds.org/stillpoint/img/\(id).jpg")!,
            width: w, height: h,
            url: withURL ? URL(string: "https://artificial-minds.org/stillpoint/collection.html#\(id)")! : nil,
            focus: focus, retired: retired)
}

func dhlPiece(_ id: String, kind: PieceKind = .essay, status: PieceStatus = .live, date: PieceDate? = nil,
              modified: PieceDate? = nil, project: String? = nil, partOf: String? = nil,
              chapters: [Chapter] = [], experiments: [String] = []) -> Piece {
    Piece(id: id, kind: kind, url: URL(string: "https://artificial-minds.org/\(id)/\(id).html")!, title: "Title \(id)",
          date: date, modified: modified, project: project, partOf: partOf, status: status,
          chapters: chapters, experiments: experiments)
}

/// The calendar date of a day number (days since 1970-01-01), by Howard Hinnant's civil_from_days: an
/// independent inverse of `TodaysPicture.dayNumber`.
func dhlCivil(_ z0: Int) -> PieceDate {
    let z = z0 + 719_468
    let era = (z >= 0 ? z : z - 146_096) / 146_097
    let doe = z - era * 146_097
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146_096) / 365
    let y = yoe + era * 400
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
    let mp = (5 * doy + 2) / 153
    let d = doy - (153 * mp + 2) / 5 + 1
    let m = mp < 10 ? mp + 3 : mp - 9
    return PieceDate(year: m <= 2 ? y + 1 : y, month: m, day: d)
}

func dhlCalendar(_ zone: String, _ id: Calendar.Identifier = .gregorian) -> Calendar? {
    guard let tz = TimeZone(identifier: zone) else { print("DEEP no time zone \(zone) on this system"); return nil }
    var c = Calendar(identifier: id)
    c.timeZone = tz
    return c
}

func dhlDate(_ seconds: Int) -> Date { Date(timeIntervalSince1970: Double(seconds)) }

func dhlISO(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }

// MARK: - Today's picture

final class DeepTodayTests: XCTestCase {
    /// Whole-hour, half-hour and three-quarter offsets, the date line, zones whose clocks skip midnight at a
    /// daylight-saving change, and one that skipped a whole day (Apia, 30 December 2011).
    let zones = ["UTC", "Pacific/Kiritimati", "Pacific/Pago_Pago", "Asia/Kolkata", "Asia/Kathmandu", "Australia/Lord_Howe",
                 "America/St_Johns", "Australia/Adelaide", "Asia/Tehran", "America/Santiago", "America/Havana", "Asia/Beirut",
                 "America/Sao_Paulo", "Pacific/Chatham", "Europe/London", "America/New_York", "Africa/Casablanca", "Asia/Gaza",
                 "America/Asuncion", "Pacific/Apia", "Asia/Tokyo"]
    /// 2026-01-01T00:00:00Z.
    let start2026 = 1_767_225_600

    /// The reader's date by arithmetic alone: the instant plus the zone's offset, in whole days since 1970.
    func wallDay(_ t: Date, _ tz: TimeZone) -> PieceDate {
        let s = t.timeIntervalSince1970 + Double(tz.secondsFromGMT(for: t))
        return dhlCivil(Int((s / 86400).rounded(.down)))
    }

    /// Hour by hour through 2026 (and windows round odd transitions) in every zone: the day the picture is chosen by
    /// is the reader's wall-clock date, it changes at the local start of the day, and the picture changes with it.
    func testLocalDayIsTheWallClockDateInEveryZone() {
        let index = dhlFixtureIndex
        let r = TodaysPicture.rotation(for: index)!
        var windows: [ClosedRange<Int>] = [(start2026 - 86400)...(start2026 + 366 * 86400)]
        windows.append(1_324_944_000...1_325_462_400)   // 2011-12-27 .. 2012-01-02, Apia skips 30 December
        windows.append(1_541_116_800...1_541_462_400)   // 2018-11-02 .. 2018-11-06, Sao Paulo skips midnight
        windows.append(1_696_032_000...1_696_377_600)   // 2023-09-30 .. 2023-10-04, Asuncion skips midnight
        for zone in zones {
            guard let c = dhlCalendar(zone) else { continue }
            let tz = c.timeZone
            var reported = false
            func fail(_ s: String) { if !reported { print("DEEP \(zone): \(s)"); reported = true }; XCTFail("\(zone): \(s)") }
            for w in windows {
                var prev: (Int, PieceDate)?
                var seen = Set<String>()
                for s in stride(from: w.lowerBound, through: w.upperBound, by: 3600) {
                    let t = dhlDate(s)
                    let got = TodaysPicture.localDay(t, calendar: c), want = wallDay(t, tz)
                    if got != want { fail("at \(s) localDay \(got) but the wall clock says \(want)"); break }
                    if s % (7 * 3600) == 0 {
                        let pic = TodaysPicture.today(index: index, now: t, calendar: c)?.id
                        if pic != TodaysPicture.id(on: want, rotation: r) { fail("at \(s) today() is \(pic ?? "nil")"); break }
                    }
                    if let p = prev, p.1 != got {
                        // Find the first second of the new day.
                        var lo = p.0, hi = s
                        while hi - lo > 1 {
                            let m = lo + (hi - lo) / 2
                            if TodaysPicture.localDay(dhlDate(m), calendar: c) == p.1 { lo = m } else { hi = m }
                        }
                        let before = TodaysPicture.localDay(dhlDate(hi - 1), calendar: c)
                        let after = TodaysPicture.localDay(dhlDate(hi), calendar: c)
                        if before != wallDay(dhlDate(hi - 1), tz) || after != wallDay(dhlDate(hi), tz) {
                            fail("the day changes at \(hi) from \(before) to \(after), not on the wall clock's date"); break
                        }
                        if TodaysPicture.dayNumber(after) > TodaysPicture.dayNumber(before), !seen.contains(after.description) {
                            let sod = c.startOfDay(for: dhlDate(hi))
                            if abs(sod.timeIntervalSince1970 - Double(hi)) > 1 {
                                fail("the day \(after) begins at \(hi) but startOfDay says \(sod.timeIntervalSince1970)"); break
                            }
                        }
                        if TodaysPicture.id(on: before, rotation: r) == TodaysPicture.id(on: after, rotation: r) {
                            fail("the picture did not change from \(before) to \(after)"); break
                        }
                    }
                    seen.insert(got.description)
                    prev = (s, got)
                }
            }
        }
    }

    /// The exact second the picture changes on year ends, 29 February and days whose midnight is skipped.
    func testPictureChangesAtTheFirstSecondOfTheLocalDay() {
        let r = TodaysPicture.rotation(for: dhlFixtureIndex)!
        let cases: [(String, String, String, String)] = [
            ("Asia/Kolkata", "2026-12-31T18:30:00Z", "2026-12-31", "2027-01-01"),
            ("Asia/Kathmandu", "2026-12-31T18:15:00Z", "2026-12-31", "2027-01-01"),
            ("Pacific/Chatham", "2026-12-31T10:15:00Z", "2026-12-31", "2027-01-01"),
            ("Australia/Lord_Howe", "2026-12-31T13:00:00Z", "2026-12-31", "2027-01-01"),
            ("America/St_Johns", "2027-01-01T03:30:00Z", "2026-12-31", "2027-01-01"),
            ("Pacific/Kiritimati", "2027-12-31T10:00:00Z", "2027-12-31", "2028-01-01"),
            ("Pacific/Pago_Pago", "2028-02-29T11:00:00Z", "2028-02-28", "2028-02-29"),
            ("Asia/Kolkata", "2028-02-28T18:30:00Z", "2028-02-28", "2028-02-29"),
            ("Asia/Kolkata", "2028-02-29T18:30:00Z", "2028-02-29", "2028-03-01"),
            ("UTC", "2100-03-01T00:00:00Z", "2100-02-28", "2100-03-01"),
            ("UTC", "2024-02-29T00:00:00Z", "2024-02-28", "2024-02-29"),
            ("America/Havana", "2026-03-08T05:00:00Z", "2026-03-07", "2026-03-08"),
            ("America/Santiago", "2026-09-06T04:00:00Z", "2026-09-05", "2026-09-06"),
            ("America/Sao_Paulo", "2018-11-04T03:00:00Z", "2018-11-03", "2018-11-04"),
        ]
        for (zone, iso, before, after) in cases {
            guard let c = dhlCalendar(zone) else { continue }
            let t = dhlISO(iso)
            let a = TodaysPicture.localDay(t.addingTimeInterval(-1), calendar: c), b = TodaysPicture.localDay(t, calendar: c)
            if a.description != before || b.description != after {
                print("DEEP \(zone) \(iso): days \(a) then \(b), expected \(before) then \(after)")
            }
            XCTAssertEqual(a.description, before, "\(zone) \(iso)")
            XCTAssertEqual(b.description, after, "\(zone) \(iso)")
            let pa = TodaysPicture.today(index: dhlFixtureIndex, now: t.addingTimeInterval(-1), calendar: c)?.id
            let pb = TodaysPicture.today(index: dhlFixtureIndex, now: t, calendar: c)?.id
            XCTAssertEqual(pa, TodaysPicture.id(on: PieceDate(before)!, rotation: r), "\(zone) \(iso)")
            XCTAssertEqual(pb, TodaysPicture.id(on: PieceDate(after)!, rotation: r), "\(zone) \(iso)")
            XCTAssertNotEqual(pa, pb, "\(zone) \(iso): the picture changes at the local midnight")
            // The widget's next entry after the day before is exactly this second.
            let tl = TodaysPicture.timeline(index: dhlFixtureIndex, from: t.addingTimeInterval(-3600), count: 2, calendar: c)
            XCTAssertEqual(tl.count, 2)
            if tl.count == 2 {
                XCTAssertEqual(tl[1].date, t, "\(zone) \(iso): the widget's midnight")
                XCTAssertEqual(tl[1].day.description, after, "\(zone) \(iso)")
                XCTAssertEqual(tl[1].pictureID, pb, "\(zone) \(iso)")
            }
        }
    }

    /// Over any run of `count` days the rotation shows every picture once, then repeats, before and after its start.
    func testRotationRepeatsAndCoversTheCollection() {
        let index = dhlFixtureIndex
        guard let r = TodaysPicture.rotation(for: index) else { return XCTFail("no rotation") }
        let live = index.pictures.filter { $0.retired == nil }.map(\.id)
        XCTAssertEqual(r.ids.sorted(), live.sorted(), "the stand-in holds every live picture once")
        XCTAssertEqual(TodaysPicture.rotation(for: index), r, "the same order every time")
        let n = r.ids.count
        var rng = DHLRandom(1)
        for _ in 0..<300 {
            let d0 = rng.int(-20000...40000)
            let window = (0..<n).map { TodaysPicture.id(on: dhlCivil(d0 + $0), rotation: r) }
            if Set(window).count != n { print("DEEP window from day \(d0) repeats a picture"); XCTFail("day \(d0)"); break }
            XCTAssertEqual(TodaysPicture.id(on: dhlCivil(d0 + n), rotation: r), window[0], "day \(d0)")
            XCTAssertEqual(TodaysPicture.id(on: dhlCivil(d0 - n), rotation: r), window[0], "day \(d0)")
        }
        for _ in 0..<300 {
            let m = rng.int(1...60)
            let ids = (0..<m).map { "r\($0)" }
            let start = dhlCivil(rng.int(-200_000...200_000))
            let rot = Rotation(start: start, ids: ids)
            let base = TodaysPicture.dayNumber(start)
            for k in [-3 * m - 1, -m, -1, 0, 1, m - 1, m, 5 * m + 2, 1_000_003] {
                let want = ids[((k % m) + m) % m]
                let got = TodaysPicture.id(on: dhlCivil(base + k), rotation: rot)
                if got != want { print("DEEP rotation of \(m) from \(start): day +\(k) gives \(got), not \(want)") }
                XCTAssertEqual(got, want)
            }
        }
    }

    /// The mock's shuffle is a permutation and the same for the same seed, at every size.
    func testShuffleIsADeterministicPermutation() {
        for n in 0...160 {
            let items = Array(0..<n)
            for seed: UInt32 in [0, 1, 20260101, 0xFFFF_FFFF, UInt32(n) &* 2_654_435_761] {
                let a = TodaysPicture.shuffled(items, seed: seed)
                XCTAssertEqual(a.sorted(), items, "n \(n) seed \(seed)")
                XCTAssertEqual(a, TodaysPicture.shuffled(items, seed: seed), "n \(n) seed \(seed)")
            }
        }
        // Different seeds give different orders for a collection of real size.
        let ids = dhlFixtureIndex.pictures.map(\.id)
        XCTAssertNotEqual(TodaysPicture.shuffled(ids, seed: 1), TodaysPicture.shuffled(ids, seed: 2))
    }

    /// Day numbers walk the proleptic Gregorian calendar one by one from 1600 to 2400, and agree with Foundation in UTC.
    func testDayNumbersWalkTheCalendar() {
        func leap(_ y: Int) -> Bool { (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 }
        let lengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        var expected = TodaysPicture.dayNumber(PieceDate(year: 1600, month: 1, day: 1))
        XCTAssertEqual(expected, -135_140)
        var bad = 0
        for y in 1600...2400 {
            for m in 1...12 {
                let len = m == 2 && leap(y) ? 29 : lengths[m - 1]
                for d in 1...len {
                    let pd = PieceDate(year: y, month: m, day: d)
                    let got = TodaysPicture.dayNumber(pd)
                    if got != expected || dhlCivil(got) != pd {
                        if bad == 0 { print("DEEP dayNumber(\(pd)) = \(got), expected \(expected)") }
                        bad += 1
                    }
                    expected += 1
                }
            }
        }
        XCTAssertEqual(bad, 0)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        for dn in stride(from: -25567, through: 47482, by: 17) {   // 1900 .. 2100
            let c = utc.dateComponents([.year, .month, .day], from: dhlDate(dn * 86400))
            XCTAssertEqual(PieceDate(year: c.year!, month: c.month!, day: c.day!), dhlCivil(dn))
        }
    }

    /// The widget's timeline is today's pick, then one entry at the first moment of each following local day, each
    /// naming the picture `today` shows at that moment.
    func testTimelineAgreesWithTodayEverywhere() {
        let index = dhlFixtureIndex
        let r = TodaysPicture.rotation(for: index)!
        var rng = DHLRandom(2)
        let edges = ["2026-12-31T18:29:59Z", "2026-03-07T23:30:00Z", "2026-03-08T04:59:59Z", "2026-09-05T23:00:00Z",
                     "2026-09-06T03:59:59Z", "2026-04-04T23:30:00Z", "2026-04-05T03:30:00Z", "2028-02-28T23:59:59Z",
                     "2018-11-03T22:00:00Z", "2011-12-29T09:00:00Z", "2011-12-29T11:00:00Z", "2026-10-25T00:30:00Z"].map(dhlISO)
        for zone in zones {
            guard let c = dhlCalendar(zone) else { continue }
            let strict = zone != "Pacific/Apia"
            var nows = edges
            for _ in 0..<40 { nows.append(dhlDate(rng.int(1_230_768_000...2_082_758_400))) }   // 2009 .. 2036
            var reported = false
            func fail(_ s: String) { if !reported { print("DEEP \(zone): \(s)"); reported = true }; XCTFail("\(zone): \(s)") }
            for now in nows {
                for count in [1, 7, 12] {
                    let t = TodaysPicture.timeline(index: index, from: now, count: count, calendar: c)
                    guard t.count == count else { fail("\(t.count) entries for \(count) at \(now)"); continue }
                    if t[0].date != now { fail("the first entry is not now (\(now))") }
                    if t[0].day != TodaysPicture.localDay(now, calendar: c) { fail("the first entry's day at \(now)") }
                    for (i, e) in t.enumerated() {
                        if e.pictureID != TodaysPicture.id(on: e.day, rotation: r) { fail("entry \(i) names another day's picture") }
                        if TodaysPicture.localDay(e.date, calendar: c) != e.day { fail("entry \(i) at \(e.date) is labelled \(e.day)") }
                        let shown = TodaysPicture.today(index: index, now: e.date, calendar: c)?.id
                        if shown != e.pictureID { fail("entry \(i) at \(e.date): widget \(e.pictureID), app \(shown ?? "nil")") }
                        guard i > 0 else { continue }
                        if strict ? e.date <= t[i - 1].date : e.date < t[i - 1].date { fail("entry \(i) at \(e.date) is not after the one before (now \(now))") }
                        if strict {
                            if TodaysPicture.dayNumber(e.day) != TodaysPicture.dayNumber(t[i - 1].day) + 1 {
                                fail("entry \(i) is \(e.day) after \(t[i - 1].day) (now \(now))")
                            }
                            if c.startOfDay(for: e.date) != e.date { fail("entry \(i) at \(e.date) is not the start of its day") }
                            if TodaysPicture.localDay(e.date.addingTimeInterval(-1), calendar: c) == e.day {
                                fail("entry \(i) at \(e.date) is not the first second of \(e.day)")
                            }
                        }
                    }
                }
            }
            XCTAssertEqual(TodaysPicture.timeline(index: index, from: nows[0], count: 0, calendar: c), [])
        }
    }

    /// On a day whose midnight the clocks skip (the day starts at 01:00), the widget's next entries must still fall on
    /// the following local midnights: adding whole days to 01:00 puts every later change an hour late, so for an hour
    /// each night the widget shows yesterday's picture while the app shows today's.
    func testWidgetChangesAtMidnightAfterADayThatBeganAtOne() {
        let index = dhlFixtureIndex
        // (zone, the first second of the day that skips midnight, its offset after the change)
        let cases: [(String, String)] = [("America/Santiago", "2026-09-06T04:00:00Z"), ("America/Havana", "2026-03-08T05:00:00Z"),
                                         ("America/Sao_Paulo", "2018-11-04T03:00:00Z"), ("America/Asuncion", "2023-10-01T04:00:00Z")]
        for (zone, iso) in cases {
            guard let c = dhlCalendar(zone) else { continue }
            let dayStart = dhlISO(iso)
            let now = dayStart.addingTimeInterval(10 * 3600)
            let t = TodaysPicture.timeline(index: index, from: now, count: 4, calendar: c)
            XCTAssertEqual(t.count, 4)
            for i in 1..<t.count {
                // The clocks are one hour on after the change, so local midnight comes 23 hours after the late start.
                let want = dayStart.addingTimeInterval(Double(23 * 3600 + (i - 1) * 86400))
                if t[i].date != want {
                    print("DEEP \(zone), now \(now): widget entry \(i) for \(t[i].day) at \(t[i].date), local midnight is \(want)")
                }
                XCTAssertEqual(t[i].date, want, "\(zone) entry \(i)")
            }
        }
    }

    /// The app shows the next picture in the order when the rotation names one the index does not hold
    /// (`today`'s own comment); the widget's timeline must name that same picture, or the widget and the
    /// app disagree that day (and the app keeps the wrong file for the widget offline).
    func testTimelineNamesThePictureTodayShowsWhenAnIdIsMissing() {
        let pics = (0..<5).map { dhlPicture("p\($0)", 800, 600) }
        let rot = Rotation(start: PieceDate(year: 2026, month: 1, day: 1), ids: ["p0", "gone", "p1", "p2", "p3", "p4"])
        let index = ContentIndex(site: dhlSite, pieces: [dhlPiece("e1")], pictures: pics, rotation: rot)
        let utc = dhlCalendar("UTC")!
        let now = dhlDate(start2026 + 86400 + 43200)   // 2 January 2026, noon: the day of "gone"
        XCTAssertEqual(TodaysPicture.today(index: index, now: now, calendar: utc)?.id, "p1", "the app moves on to the next picture")
        let t = TodaysPicture.timeline(index: index, from: now.addingTimeInterval(-86400), count: 7, calendar: utc)
        for e in t {
            let shown = TodaysPicture.today(index: index, now: e.date, calendar: utc)?.id
            if e.pictureID != shown {
                print("DEEP rotation [p0, gone, p1...] from 2026-01-01, pictures p0-p4: widget entry for \(e.day) names \(e.pictureID), the app shows \(shown ?? "nil")")
            }
            XCTAssertEqual(e.pictureID, shown, "\(e.day)")
            XCTAssertTrue(pics.contains { $0.id == e.pictureID }, "\(e.day): the widget's entry names a picture the index holds")
        }
    }

    /// The contract (app-json-v1, section 3): `retired` lists "pictures taken out of the gallery; the app drops them".
    /// A picture named there is never today's picture.
    func testPictureInTheRetiredListIsNeverToday() throws {
        let gone = dhlFixtureIndex.pictures[0].id
        let i = try IndexDecoder.decode(Fixture.appJSON { $0["retired"] = [gone] })
        let r = try XCTUnwrap(TodaysPicture.rotation(for: i))
        if r.ids.contains(gone) { print("DEEP top-level retired [\(gone)]: the stand-in rotation still holds it") }
        XCTAssertFalse(r.ids.contains(gone), "a retired picture is not in the rotation")
        let utc = dhlCalendar("UTC")!
        var shownOn: String?
        for d in 0..<(r.ids.count + 2) {
            let now = dhlDate(start2026 + d * 86400 + 3600)
            if TodaysPicture.today(index: i, now: now, calendar: utc)?.id == gone { shownOn = TodaysPicture.localDay(now, calendar: utc).description; break }
        }
        XCTAssertNil(shownOn, "picture \(gone), retired, is today's picture on \(shownOn ?? "")")
    }

    /// A picture whose own `retired` date is set is hidden (contract, Picture: "`retired` hides the picture"), as the
    /// stand-in rotation already does; a published rotation that still names it moves on to the next picture.
    func testRetiredPictureInAPublishedRotationIsSkipped() throws {
        let pics = dhlFixtureIndex.pictures
        let ids = [pics[0].id, pics[1].id, pics[2].id]
        let i = try IndexDecoder.decode(Fixture.appJSON { top in
            var list = top["pictures"] as! [[String: Any]]
            list[0]["retired"] = "2026-11-01"
            top["pictures"] = list
            top["rotation"] = ["start": "2026-12-01", "ids": ids]
        })
        XCTAssertNotNil(i.pictures.first { $0.id == ids[0] }?.retired)
        let utc = dhlCalendar("UTC")!
        let dec1 = dhlISO("2026-12-01T12:00:00Z")
        let shown = TodaysPicture.today(index: i, now: dec1, calendar: utc)
        if shown?.retired != nil { print("DEEP rotation [\(ids.joined(separator: ", "))] with \(ids[0]) retired: today on 2026-12-01 is the retired picture") }
        XCTAssertNil(shown?.retired, "today's picture is never a retired one")
        XCTAssertNotNil(shown)
    }

    /// Rotations of one, of repeated ids, of ids all unknown, far from their start; and collections with nothing to show.
    func testOddRotationsNeverCrash() {
        let utc = dhlCalendar("UTC")!
        let now = dhlDate(start2026 + 5000)
        let one = ContentIndex(site: dhlSite, pieces: [dhlPiece("e")], pictures: [dhlPicture("only", 10, 10)],
                               rotation: Rotation(start: PieceDate(year: 2026, month: 12, day: 25), ids: ["only"]))
        for d in [-400, -1, 0, 1, 365, 40000] {
            XCTAssertEqual(TodaysPicture.today(index: one, now: now.addingTimeInterval(Double(d) * 86400), calendar: utc)?.id, "only")
        }
        let repeated = ContentIndex(site: dhlSite, pieces: [dhlPiece("e")], pictures: [dhlPicture("a", 1, 1), dhlPicture("b", 1, 1)],
                                    rotation: Rotation(start: PieceDate(year: 2026, month: 1, day: 1), ids: ["a", "a", "b"]))
        XCTAssertEqual((0..<6).map { TodaysPicture.today(index: repeated, now: now.addingTimeInterval(Double($0) * 86400), calendar: utc)?.id },
                       ["a", "a", "b", "a", "a", "b"])
        let unknown = ContentIndex(site: dhlSite, pieces: [dhlPiece("e")], pictures: [dhlPicture("a", 1, 1)],
                                   rotation: Rotation(start: PieceDate(year: 2026, month: 1, day: 1), ids: ["x", "y"]))
        XCTAssertNil(TodaysPicture.today(index: unknown, now: now, calendar: utc))
        let oneUnknown = ContentIndex(site: dhlSite, pieces: [dhlPiece("e")], pictures: [dhlPicture("a", 1, 1)],
                                      rotation: Rotation(start: PieceDate(year: 2026, month: 1, day: 1), ids: ["x"]))
        XCTAssertNil(TodaysPicture.today(index: oneUnknown, now: now, calendar: utc))
        // Far starts: year 1 and year 9999.
        for start in [PieceDate(year: 1, month: 1, day: 1), PieceDate(year: 9999, month: 12, day: 31), PieceDate(year: 2028, month: 2, day: 29)] {
            let rot = Rotation(start: start, ids: ["a", "b", "c"])
            let got = TodaysPicture.id(on: PieceDate(year: 2026, month: 12, day: 12), rotation: rot)
            XCTAssertTrue(["a", "b", "c"].contains(got))
        }
        // Nothing to show: no pictures, or every one retired, and an empty published rotation.
        let none = ContentIndex(site: dhlSite, pieces: [dhlPiece("e")])
        XCTAssertNil(TodaysPicture.rotation(for: none))
        XCTAssertNil(TodaysPicture.today(index: none, now: now, calendar: utc))
        XCTAssertEqual(TodaysPicture.timeline(index: none, from: now, count: 7, calendar: utc), [])
        let allRetired = ContentIndex(site: dhlSite, pieces: [dhlPiece("e")],
                                      pictures: [dhlPicture("a", 1, 1, retired: PieceDate(year: 2026)), dhlPicture("b", 1, 1, retired: PieceDate(year: 2026))])
        XCTAssertNil(TodaysPicture.rotation(for: allRetired))
        XCTAssertNil(TodaysPicture.today(index: allRetired, now: now, calendar: utc))
        let emptyPublished = ContentIndex(site: dhlSite, pieces: [dhlPiece("e")], pictures: [dhlPicture("a", 1, 1)],
                                          rotation: Rotation(start: PieceDate(year: 2026, month: 1, day: 1), ids: []))
        XCTAssertEqual(TodaysPicture.rotation(for: emptyPublished)?.ids, ["a"], "an empty published rotation falls back to the stand-in")
    }

    /// A reader whose calendar is not Gregorian (Buddhist, Hebrew, Islamic, Japanese, Persian...) sees the same picture
    /// on the same day, and gets the same widget timeline, as a Gregorian reader in the same zone.
    func testOtherCalendarsGiveTheSameDaysAndPictures() {
        let index = dhlFixtureIndex
        let ids: [Calendar.Identifier] = [.buddhist, .hebrew, .islamicUmmAlQura, .islamic, .japanese, .persian, .chinese, .indian,
                                          .iso8601, .ethiopicAmeteMihret, .republicOfChina, .coptic]
        var rng = DHLRandom(3)
        for zone in ["Asia/Kolkata", "America/Santiago", "Pacific/Chatham", "UTC"] {
            guard let g = dhlCalendar(zone) else { continue }
            var nows = ["2026-09-06T04:00:00Z", "2026-12-31T18:30:00Z", "2028-02-29T12:00:00Z"].map(dhlISO)
            for _ in 0..<25 { nows.append(dhlDate(rng.int(1_600_000_000...2_000_000_000))) }
            for id in ids {
                guard let c = dhlCalendar(zone, id) else { continue }
                for now in nows {
                    XCTAssertEqual(TodaysPicture.localDay(now, calendar: c), TodaysPicture.localDay(now, calendar: g), "\(id) \(zone) \(now)")
                    XCTAssertEqual(TodaysPicture.today(index: index, now: now, calendar: c)?.id,
                                   TodaysPicture.today(index: index, now: now, calendar: g)?.id, "\(id) \(zone) \(now)")
                    let a = TodaysPicture.timeline(index: index, from: now, count: 7, calendar: c)
                    let b = TodaysPicture.timeline(index: index, from: now, count: 7, calendar: g)
                    if a != b { print("DEEP \(id) calendar in \(zone) from \(now): timeline \(a.map(\.day.description)) vs gregorian \(b.map(\.day.description))") }
                    XCTAssertEqual(a, b, "\(id) \(zone) \(now)")
                }
            }
        }
    }
}

// MARK: - The widget's fit

final class DeepWidgetFitTests: XCTestCase {
    /// Checks every promise of `WidgetFit.fit` for one input; returns what broke.
    func broken(_ pw: Double, _ ph: Double, _ bw: Double, _ bh: Double, _ focus: Picture.Focus?) -> String? {
        let f = WidgetFit.fit(pictureWidth: pw, pictureHeight: ph, boxWidth: bw, boxHeight: bh, focus: focus)
        let pa = pw / ph, ba = bw / bh
        let vis = min(pa, ba) / max(pa, ba)
        switch f {
        case .whole:
            if vis >= WidgetFit.threshold && vis.isFinite && pw > 0 && ph > 0 && bw > 0 && bh > 0 && pa.isFinite && ba.isFinite {
                return "whole though \(vis) of the picture would stay"
            }
        case .fill(let v, let ox, let oy):
            guard v.isFinite, ox.isFinite, oy.isFinite else { return "fill with a non-finite value (\(v), \(ox), \(oy))" }
            if v < WidgetFit.threshold || v > 1 { return "fill keeps \(v) of the picture" }
            if ox < 0 || oy < 0 || ox > 1 - v + 1e-12 || oy > 1 - v + 1e-12 { return "origin (\(ox), \(oy)) outside the picture for \(v)" }
            if pa.isFinite && ba.isFinite && abs(v - vis) > 1e-12 { return "keeps \(v), not \(vis)" }
            if pa > ba {
                if oy != 0 { return "cuts the sides but moves the top to \(oy)" }
                let fx = min(1, max(0, focus?.x ?? 0.5))
                if focus?.x.isFinite ?? true, fx < ox - 1e-12 || fx > ox + v + 1e-12 { return "the focus x \(fx) falls outside [\(ox), \(ox + v)]" }
                if focus == nil, abs(ox - (1 - v) / 2) > 1e-12 { return "no focus but not centred: \(ox)" }
            } else {
                if ox != 0 { return "cuts top and bottom but moves the left to \(ox)" }
                let fy = min(1, max(0, focus?.y ?? 0.5))
                if focus?.y.isFinite ?? true, fy < oy - 1e-12 || fy > oy + v + 1e-12 { return "the focus y \(fy) falls outside [\(oy), \(oy + v)]" }
                if focus == nil, abs(oy - (1 - v) / 2) > 1e-12 { return "no focus but not centred: \(oy)" }
            }
        }
        return nil
    }

    func testFitPropertiesOverManyShapes() {
        var rng = DHLRandom(11)
        var fails = 0
        for _ in 0..<150_000 {
            let bw = rng.logUniform(1e-3, 1e7), bh = bw / rng.logUniform(0.05, 20)
            let ba = bw / bh
            let pa = rng.chance(0.7) ? ba * exp(rng.double(-0.45, 0.45)) : ba * rng.logUniform(1e-6, 1e6)
            let ph = rng.logUniform(1e-3, 1e8), pw = ph * pa
            let focus: Picture.Focus? = rng.chance(0.3) ? nil
                : .init(x: rng.chance(0.1) ? rng.pick([0, 1, -3, 7]) : rng.double(-0.3, 1.3), y: rng.chance(0.1) ? rng.pick([0, 1, -3, 7]) : rng.double(-0.3, 1.3))
            if let why = broken(pw, ph, bw, bh, focus) {
                if fails == 0 { print("DEEP widget fit \(pw)x\(ph) in \(bw)x\(bh) focus \(String(describing: focus)): \(why)") }
                fails += 1
                continue
            }
            // Turning everything a quarter turn swaps the axes and nothing else.
            let vis = min(pw / ph, ba) / max(pw / ph, ba)
            guard abs(vis - WidgetFit.threshold) > 1e-9 else { continue }
            let a = WidgetFit.fit(pictureWidth: pw, pictureHeight: ph, boxWidth: bw, boxHeight: bh, focus: focus)
            let b = WidgetFit.fit(pictureWidth: ph, pictureHeight: pw, boxWidth: bh, boxHeight: bw,
                                  focus: focus.map { .init(x: $0.y, y: $0.x) })
            switch (a, b) {
            case (.whole, .whole): break
            case let (.fill(v1, x1, y1), .fill(v2, x2, y2)):
                if abs(v1 - v2) > 1e-9 || abs(x1 - y2) > 1e-9 || abs(y1 - x2) > 1e-9 {
                    if fails == 0 { print("DEEP widget fit \(pw)x\(ph) in \(bw)x\(bh): turned a quarter it gives \(b), not the mirror of \(a)") }
                    fails += 1
                }
            default:
                if fails == 0 { print("DEEP widget fit \(pw)x\(ph) in \(bw)x\(bh): \(a) but turned \(b)") }
                fails += 1
            }
            // Scaling the picture or the box changes nothing.
            let k = rng.logUniform(1e-3, 1e3)
            let c = WidgetFit.fit(pictureWidth: pw * k, pictureHeight: ph * k, boxWidth: bw / k, boxHeight: bh / k, focus: focus)
            switch (a, c) {
            case (.whole, .whole): break
            case let (.fill(v1, x1, y1), .fill(v2, x2, y2)):
                if abs(v1 - v2) > 1e-9 || abs(x1 - x2) > 1e-9 || abs(y1 - y2) > 1e-9 { fails += 1 }
            default: fails += 1
            }
        }
        XCTAssertEqual(fails, 0)
    }

    /// Zero, negative, infinite and not-a-number sizes and focus points: the whole picture, or a fill that is finite.
    func testDamagedSizesNeverGiveABrokenFill() {
        let odd: [Double] = [0, -0.0, -1, .nan, .infinity, -.infinity, .leastNonzeroMagnitude, .greatestFiniteMagnitude, 1, 158]
        for pw in odd { for ph in odd { for bw in odd { for bh in odd {
            for focus in [nil, Picture.Focus(x: .nan, y: .nan), Picture.Focus(x: .infinity, y: -.infinity), Picture.Focus(x: 0.3, y: 0.9)] {
                let f = WidgetFit.fit(pictureWidth: pw, pictureHeight: ph, boxWidth: bw, boxHeight: bh, focus: focus)
                if !(pw > 0 && ph > 0 && bw > 0 && bh > 0) { XCTAssertEqual(f, .whole, "\(pw) \(ph) \(bw) \(bh)") }
                if case .fill(let v, let x, let y) = f {
                    let ok = v.isFinite && x.isFinite && y.isFinite && v >= 0.75 && v <= 1 && x >= 0 && y >= 0 && x <= 1 - v + 1e-12 && y <= 1 - v + 1e-12
                    if !ok { print("DEEP widget fit \(pw)x\(ph) in \(bw)x\(bh) focus \(String(describing: focus)): \(f)") }
                    XCTAssertTrue(ok, "\(pw) \(ph) \(bw) \(bh) \(String(describing: focus)): \(f)")
                }
            }
        } } } }
    }

    /// "At least 75%": a 3:4 or 4:3 picture fills a square exactly at the threshold; a hair beyond, the whole shows.
    /// Every fixture picture at every widget size of every iPhone and iPad keeps the promises.
    func testThresholdAndEveryRealWidgetSize() {
        XCTAssertEqual(WidgetFit.fit(pictureWidth: 3, pictureHeight: 4, boxWidth: 158, boxHeight: 158), .fill(visible: 0.75, originX: 0, originY: 0.125))
        guard case .fill(let v, _, _) = WidgetFit.fit(pictureWidth: 4, pictureHeight: 3, boxWidth: 170, boxHeight: 170) else { return XCTFail("4:3 in a square") }
        XCTAssertEqual(v, 0.75, accuracy: 1e-15)
        XCTAssertEqual(WidgetFit.fit(pictureWidth: 3, pictureHeight: 4.001, boxWidth: 158, boxHeight: 158), .whole)
        XCTAssertEqual(WidgetFit.fit(pictureWidth: 4.001, pictureHeight: 3, boxWidth: 158, boxHeight: 158), .whole)
        let sizes: [(Double, Double)] = [(141, 141), (148, 148), (155, 155), (158, 158), (164, 164), (169, 169), (170, 170), (155, 155),
                                         (292, 141), (305, 141), (321, 148), (329, 155), (338, 158), (348, 159), (360, 169), (364, 170),
                                         (292, 311), (305, 305), (321, 324), (329, 345), (338, 354), (348, 357), (360, 376), (364, 382),
                                         (306, 306), (322, 322), (658, 322), (715, 338), (750, 361)]
        for p in dhlFixtureIndex.pictures {
            for (w, h) in sizes {
                if let why = broken(Double(p.width), Double(p.height), w, h, p.focus) {
                    print("DEEP picture \(p.id) (\(p.width)x\(p.height)) in \(w)x\(h): \(why)")
                    XCTFail("\(p.id) in \(w)x\(h): \(why)")
                }
            }
        }
    }
}

// MARK: - Home's geometry: slices, band heights, cover plans

final class DeepHomeGeometryTests: XCTestCase {
    func randomBox(_ rng: inout DHLRandom, minSize: Double) -> [Double] {
        let w = rng.double(minSize, 1), h = rng.double(minSize, 1)
        let l = rng.double(0, 1 - w), t = rng.double(0, 1 - h)
        return [l, t, l + w, t + h]
    }

    /// frameB's rest pose over generated windows, pictures and boxes: finite, the size is the scale times the
    /// picture, a cover covers the window, and a fill keeps the window inside the ink box.
    func testSliceBandProperties() {
        var rng = DHLRandom(21)
        var fails = 0
        for _ in 0..<60_000 {
            let w = rng.logUniform(1, 4000), h = rng.logUniform(1, 600)
            let nw = rng.logUniform(8, 12000), nh = rng.logUniform(8, 12000)
            let sub: [Double]? = rng.chance(0.3) ? nil : randomBox(&rng, minSize: 0.05)
            let ink: [Double]? = rng.chance(0.3) ? nil : randomBox(&rng, minSize: 0.05)
            let cover = rng.chance(0.5), fill = rng.chance(0.5)
            let p = SliceFrame.band(w: w, h: h, nw: nw, nh: nh, sub: sub, ink: ink, cover: cover, fill: fill)
            var why: String?
            if ![p.scale, p.x, p.y, p.width, p.height].allSatisfy(\.isFinite) || p.scale <= 0 { why = "not finite: \(p)" }
            else if abs(p.width - nw * p.scale) > 1e-9 * p.width || abs(p.height - nh * p.scale) > 1e-9 * p.height { why = "size is not scale times the picture: \(p)" }
            else if cover && ink == nil && (p.x > 1e-6 * w || p.y > 1e-6 * h || p.x + p.width < w * (1 - 1e-9) || p.y + p.height < h * (1 - 1e-9)) {
                why = "a cover leaves the window bare: \(p)"
            } else if fill {
                let k = ink ?? [0, 0, 1, 1]
                let l = -p.x / p.width, r = (w - p.x) / p.width, t = -p.y / p.height, b = (h - p.y) / p.height
                if l < k[0] - 1e-9 || r > k[2] + 1e-9 || t < k[1] - 1e-9 || b > k[3] + 1e-9 {
                    why = "a fill shows [\(l), \(t), \(r), \(b)] outside the ink \(k)"
                }
            }
            if let why {
                if fails == 0 { print("DEEP slice w \(w) h \(h) nw \(nw) nh \(nh) sub \(String(describing: sub)) ink \(String(describing: ink)) cover \(cover) fill \(fill): \(why)") }
                fails += 1
            }
        }
        XCTAssertEqual(fails, 0)
    }

    /// Every bundled card's slice and every cell of the gallery's six, at every band size from a sliver to a wall.
    func testSlicesOfTheBundledCardsAtEverySize() throws {
        let art = try HomeArt.decode(Fixture.data("home-art.json"))
        var rng = DHLRandom(22)
        for card in art.cards {
            for _ in 0..<400 {
                let w = rng.logUniform(1, 5000), h = rng.logUniform(1, 800)
                if let p = SliceFrame.single(card, w: w, h: h) {
                    let ok = [p.scale, p.x, p.y, p.width, p.height].allSatisfy(\.isFinite) && p.scale > 0
                    if !ok { print("DEEP card \(card.number) slice at \(w)x\(h): \(p)") }
                    XCTAssertTrue(ok, "card \(card.number) at \(w)x\(h)")
                }
                for i in 0..<card.pics.count where card.kind == .mosaic {
                    guard let p = SliceFrame.cell(card, index: i, w: w, h: h) else { continue }
                    let covers = p.x <= 1e-6 * w && p.y <= 1e-6 * h && p.x + p.width >= w * (1 - 1e-9) && p.y + p.height >= h * (1 - 1e-9)
                    if !covers { print("DEEP card \(card.number) cell \(i) at \(w)x\(h) leaves paper: \(p)") }
                    XCTAssertTrue(covers, "card \(card.number) cell \(i) at \(w)x\(h)")
                }
            }
            XCTAssertNil(SliceFrame.cell(card, index: card.pics.count, w: 100, h: 60))
        }
    }

    /// A window with no height or no width (a band before its first layout, or mid-animation) still places the picture
    /// at finite numbers: a not-a-number offset handed to the view is never right.
    func testSliceOfAnEmptyWindowStaysFinite() throws {
        let art = try HomeArt.decode(Fixture.data("home-art.json"))
        var firstBad: String?
        // A card the art file does not frame: the index's own card picture, cropped at its centre.
        let plain = HomeArt.Card(number: 99, address: URL(string: "https://artificial-minds.org/new/new.html")!, closed: [], lines: [], when: nil,
                                 kind: .one, far: 1.5, alt: "", pics: [HomeArt.Pic(url: URL(string: "https://artificial-minds.org/new/card.jpg")!,
                                                                                    width: 1200, height: 800, alt: "", tint: nil)],
                                 frame: nil, frames: [])
        for card in art.cards + [plain] {
            for (w, h) in [(0.0, 0.0), (390.0, 0.0), (0.0, 70.0)] {
                // As the app's ArtSlice calls it: the gallery's six cells (each at least a point wide), else one slice.
                let placements = card.kind == .mosaic ? (0..<card.pics.count).compactMap { SliceFrame.cell(card, index: $0, w: max(1, w), h: h) }
                    : [SliceFrame.single(card, w: w, h: h)].compactMap { $0 }
                for p in placements {
                    let ok = [p.scale, p.x, p.y, p.width, p.height].allSatisfy(\.isFinite)
                    if !ok && firstBad == nil { firstBad = "card \(card.number) (\(card.kind)) at \(w)x\(h): \(p)" }
                    XCTAssertTrue(ok, "card \(card.number) at \(w)x\(h): \(p)")
                }
            }
        }
        if let firstBad { print("DEEP slice of an empty window: \(firstBad)") }
    }

    /// The band height is the website's clamp: never outside its bounds, never shorter for a wider window.
    func testBandHeightsAreClampedAndMonotonic() throws {
        let art = try HomeArt.decode(Fixture.data("home-art.json"))
        var lastA = -Double.infinity, lastL = -Double.infinity
        for i in -100...30000 {
            let w = Double(i) * 0.1
            let a = art.bandHeight(width: w), l = Layout.bandHeight(width: w)
            XCTAssertTrue(a >= art.bandMin && a <= art.bandMax && a >= lastA, "home-art band at \(w): \(a)")
            XCTAssertTrue(l >= 62 && l <= 92 && l >= lastL, "layout band at \(w): \(l)")
            XCTAssertEqual(a, l, accuracy: 1e-9, "the bundled band settings are the website's clamp(62px, 17.4vw, 92px)")
            lastA = a; lastL = l
        }
        for w in [Double.nan, .infinity, -.infinity] {
            XCTAssertTrue((62...92).contains(Layout.bandHeight(width: w)), "\(w)")
            XCTAssertTrue((art.bandMin...art.bandMax).contains(art.bandHeight(width: w)), "\(w)")
        }
        var rng = DHLRandom(23)
        for _ in 0..<500 {
            var a = HomeArt()
            a.bandMin = rng.double(0, 200); a.bandMax = a.bandMin + rng.double(0, 200); a.bandVW = rng.double(0, 50)
            var last = -Double.infinity
            for i in 0...400 {
                let h = a.bandHeight(width: Double(i) * 10)
                XCTAssertTrue(h >= a.bandMin && h <= a.bandMax && h >= last)
                last = h
            }
        }
    }

    struct GenSample { var fw: Double; var title: [[Double]]; var ls: Double; var centred: Bool; var pic: [Double]?; var src: String }

    /// Cover plans built from generated samples: nil outside the measured widths, the sample itself at a measured
    /// width, and between two samples of the same shape every number lies between theirs, on the straight line.
    func testCoverPlanMixesStayBetweenTheirSamples() throws {
        var rng = DHLRandom(24)
        var pages: [String: Any] = [:]
        var truth: [String: [GenSample]] = [:]
        var titles: [String: String] = [:]
        func q(_ a: Double, _ b: Double) -> Double { (rng.double(a, b) * 8).rounded() / 8 }
        for pg in 0..<12 {
            let address = "https://artificial-minds.org/page-\(pg)/page-\(pg).html"
            let count = rng.int(1...6)
            var fw = rng.double(280, 400)
            let fixedParts = rng.chance(0.6) ? rng.int(0...3) : nil
            let fixedPic = rng.chance(0.6) ? rng.chance(0.5) : nil
            var samples: [GenSample] = []
            for _ in 0..<count {
                let parts = fixedParts ?? rng.int(0...3)
                let title = (0..<parts).map { _ in (0..<6).map { _ in q(-50, 900) } }
                let hasPic = fixedPic ?? rng.chance(0.5)
                samples.append(GenSample(fw: fw.rounded(), title: title, ls: q(-1, 2), centred: rng.chance(0.5),
                                         pic: hasPic ? (0..<4).map { _ in q(0, 1000) } : nil, src: "https://artificial-minds.org/i\(rng.int(0...9)).webp"))
                fw += rng.double(2, 300)
            }
            truth[address] = samples
            titles[address] = "Page \(pg)"
            pages[address] = ["title": "Page \(pg)", "at": samples.reversed().map { s -> [String: Any] in
                var o: [String: Any] = ["fw": s.fw, "ti": s.title, "ls": s.ls, "al": s.centred ? "c" : "l", "src": s.src]
                if let p = s.pic { o["p"] = p }
                return o
            }]
        }
        let plan = try CoverPlan.decode(JSONSerialization.data(withJSONObject: ["pages": pages]))
        var fails = 0
        func fail(_ s: String) { if fails == 0 { print("DEEP cover plan: \(s)") }; fails += 1 }
        for (address, samples) in truth {
            let u = URL(string: address)!
            XCTAssertEqual(plan.title(for: u), titles[address])
            let first = samples.first!.fw, last = samples.last!.fw
            var widths = stride(from: first - 6, through: last + 6, by: 0.37).map { $0 }
            widths += samples.map(\.fw) + samples.map { $0.fw + 0.49 } + samples.map { $0.fw - 0.49 }
            for width in widths {
                let got = plan.placement(for: u, width: width)
                if width < first - 0.5 || width > last + 0.5 {
                    if got != nil { fail("\(address) at \(width), outside \(first)...\(last), gives a placement") }
                    continue
                }
                guard let got else { fail("\(address) at \(width), inside \(first)...\(last), gives nil"); continue }
                func box(_ b: CoverPlan.Box) -> [Double] { [b.x, b.y, b.w, b.h] }
                if let exact = samples.first(where: { abs($0.fw - width) < 0.5 }) {
                    if got.title.map({ box($0.box) + [$0.fontSize, $0.lineHeight] }) != exact.title || got.picture.map(box) != exact.pic
                        || got.pictureURL?.absoluteString != exact.src || got.title.contains(where: { $0.centered != exact.centred || $0.letterSpacing != exact.ls }) {
                        fail("\(address) at \(width) is not the sample at \(exact.fw)")
                    }
                    continue
                }
                let hi = samples.firstIndex { $0.fw > width }!
                let a = samples[hi - 1], b = samples[hi]
                let f = (width - a.fw) / (b.fw - a.fw)
                if a.title.count != b.title.count || (a.pic == nil) != (b.pic == nil) {
                    let near = f < 0.5 ? a : b
                    if got.title.map({ box($0.box) + [$0.fontSize, $0.lineHeight] }) != near.title || got.picture.map(box) != near.pic {
                        fail("\(address) at \(width): unlike samples, but not the nearer one")
                    }
                    continue
                }
                var values: [(Double, Double, Double)] = []
                for (k, g) in got.title.enumerated() {
                    let mine: [Double] = box(g.box) + [g.fontSize, g.lineHeight]
                    for j in 0..<6 { values.append((mine[j], a.title[k][j], b.title[k][j])) }
                    values.append((g.letterSpacing, a.ls, b.ls))
                }
                if let gp = got.picture, let ap = a.pic, let bp = b.pic {
                    let mine = box(gp)
                    for j in 0..<4 { values.append((mine[j], ap[j], bp[j])) }
                }
                for (v, x, y) in values {
                    let line = x + (y - x) * f
                    if !v.isFinite || v < min(x, y) - 1e-9 || v > max(x, y) + 1e-9 || abs(v - line) > 1e-9 * max(1, abs(line)) {
                        fail("\(address) at \(width): \(v) is not between \(x) and \(y) on the line (\(line))"); break
                    }
                }
            }
            XCTAssertNil(plan.placement(for: u, width: .nan))
            XCTAssertNil(plan.placement(for: u, width: .infinity))
            XCTAssertNil(plan.placement(for: u, width: -.infinity))
        }
        XCTAssertEqual(fails, 0)
    }

    /// Damaged cover and home-art files decode what they can and drop the rest, never crashing.
    func testDamagedCoverAndHomeArtFilesDecode() throws {
        XCTAssertThrowsError(try CoverPlan.decode(Data("[]".utf8)))
        XCTAssertThrowsError(try CoverPlan.decode(Data("{\"pages\": 3}".utf8)))
        XCTAssertThrowsError(try CoverPlan.decode(Data()))
        let junk: [String: Any] = ["pages": [
            "https://artificial-minds.org/a.html": ["at": [["fw": "wide"], ["fw": 320, "ti": [[1, 2, 3, 4, 5]], "p": [1, 2, 3]],
                                                       ["fw": 390, "ti": [[1, 2, 3, 4, 5, 6], "x", [1, 2, 3, 4, 5, "six"]], "p": [1, 2, 3, 4], "src": 7],
                                                       7, NSNull()]],
            "not a url ://": ["at": []],
            "https://artificial-minds.org/b.html": "nothing",
            "https://artificial-minds.org/c.html": ["at": "none", "title": 5],
        ]]
        let plan = try CoverPlan.decode(JSONSerialization.data(withJSONObject: junk))
        let a = URL(string: "https://artificial-minds.org/a.html")!
        let at390 = try XCTUnwrap(plan.placement(for: a, width: 390))
        XCTAssertEqual(at390.title.count, 1, "only the title part with six numbers")
        XCTAssertNotNil(at390.picture)
        XCTAssertNil(at390.pictureURL)
        XCTAssertNil(try XCTUnwrap(plan.placement(for: a, width: 320)).picture, "a picture box of three numbers is dropped")
        XCTAssertNil(plan.placement(for: URL(string: "https://artificial-minds.org/c.html")!, width: 390))
        XCTAssertNil(plan.title(for: URL(string: "https://artificial-minds.org/c.html")!))
        // The same page under other spellings of its address.
        for s in ["https://artificial-minds.org/a.html#x", "http://www.artificial-minds.org/a.html", "https://artificial-minds.org/a.html?y=1"] {
            XCTAssertNotNil(plan.placement(for: URL(string: s)!, width: 390), s)
        }

        XCTAssertThrowsError(try HomeArt.decode(Data("[1]".utf8)))
        let art: [String: Any] = ["band": "tall", "pr": "x", "cards": [
            ["n": "1", "address": "https://artificial-minds.org/a.html"],
            ["n": 2, "address": 5],
            ["n": 3, "address": "https://artificial-minds.org/c.html", "kind": "spiral", "far": "wide", "closed": [1, "x"],
             "pics": [["url": "https://artificial-minds.org/p.jpg", "w": 0, "h": 10], ["url": "https://artificial-minds.org/q.jpg", "w": 10, "h": 20],
                      ["url": 5, "w": 10, "h": 10], ["url": "https://artificial-minds.org/r.jpg", "w": -4, "h": 10], "junk"],
             "lines": [["t": "One"], ["nowrap": true], ["t": "Two", "nowrap": "yes"]],
             "frame": ["ink": [0, 0, 1], "bs": [0.1, 0.1, 0.9, 0.9], "ss": "no"], "frames": [["ink": [0, 0, 1, 1]], 4]],
            "junk",
        ]]
        let a2 = try HomeArt.decode(JSONSerialization.data(withJSONObject: art))
        XCTAssertEqual(a2.cards.map(\.number), [3])
        let c = a2.cards[0]
        XCTAssertEqual(c.kind, .one)
        XCTAssertEqual(c.far, 1.5)
        XCTAssertEqual(c.pics.map(\.url.lastPathComponent), ["q.jpg"], "only pictures with a positive size")
        XCTAssertEqual(c.lines.map(\.text), ["One", "Two"])
        XCTAssertNil(c.frame?.ink)
        XCTAssertEqual(c.frame?.bs, [0.1, 0.1, 0.9, 0.9])
        XCTAssertEqual(a2.pr, HomeArt().pr)
        XCTAssertNotNil(SliceFrame.single(c, w: 390, h: 70))
        XCTAssertEqual(a2.lines(for: URL(string: "https://artificial-minds.org/c.html")!)?.count, 2)
        XCTAssertNil(a2.lines(for: URL(string: "https://artificial-minds.org/zzz.html")!))
        // The bundled cards are found under every spelling of their address.
        let bundled = try HomeArt.decode(Fixture.data("home-art.json"))
        for card in bundled.cards {
            var comps = URLComponents(url: card.address, resolvingAgainstBaseURL: false)!
            comps.fragment = "somewhere"
            comps.scheme = "http"
            comps.host = "www.artificial-minds.org"
            XCTAssertEqual(bundled.card(for: comps.url!)?.number, card.number, comps.url!.absoluteString)
        }
    }
}

// MARK: - Card motions

final class DeepCardMotionTests: XCTestCase {
    /// The eases: clamped to [0, 1], rising, close to an exact solution, and the in-out curve symmetric.
    func testBezierCurvesRiseStayInRangeAndAreAccurate() {
        func exact(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ x: Double) -> Double {
            if x <= 0 { return 0 }; if x >= 1 { return 1 }
            var lo = 0.0, hi = 1.0
            for _ in 0..<80 {
                let t = (lo + hi) / 2
                let v = 3 * x1 * t * (1 - t) * (1 - t) + 3 * x2 * t * t * (1 - t) + t * t * t
                if v < x { lo = t } else { hi = t }
            }
            let t = (lo + hi) / 2
            return 3 * y1 * t * (1 - t) * (1 - t) + 3 * y2 * t * t * (1 - t) + t * t * t
        }
        var curves: [(Double, Double, Double, Double)] = [(0.42, 0, 0.58, 1), HomeMotion.curve, Motion.curve, (0.2, 0.7, 0.2, 1), (0.25, 0.1, 0.25, 1)]
        var rng = DHLRandom(31)
        for _ in 0..<60 { curves.append((rng.double(0.05, 0.95), rng.double(0, 1), rng.double(0.05, 0.95), rng.double(0, 1))) }
        var fails = 0
        for (x1, y1, x2, y2) in curves {
            var last = -Double.infinity
            for i in -200...1200 {
                let x = Double(i) / 1000
                let y = CardMotion.bezier(x1, y1, x2, y2, x)
                let want = exact(x1, y1, x2, y2, x)
                let tol = 2e-3
                if !y.isFinite || y < 0 || y > 1 || y < last - tol || abs(y - want) > tol {
                    if fails == 0 { print("DEEP bezier(\(x1), \(y1), \(x2), \(y2)) at \(x) = \(y), exact \(want), before \(last)") }
                    fails += 1
                }
                last = max(last, y)
            }
            XCTAssertEqual(CardMotion.bezier(x1, y1, x2, y2, 0), 0)
            XCTAssertEqual(CardMotion.bezier(x1, y1, x2, y2, 1), 1)
        }
        for i in 0...1000 {
            let f = Double(i) / 1000
            XCTAssertEqual(CardMotion.easeInOut(f) + CardMotion.easeInOut(1 - f), 1, accuracy: 1e-4, "ease-in-out is symmetric at \(f)")
        }
        XCTAssertEqual(fails, 0)
        XCTAssertEqual(CardMotion.bezier(0.42, 0, 0.58, 1, 7), CardMotion.bezier(0.42, 0, 0.58, 1, 7), "the same every time")
    }

    /// Keyframes: each keyframe's value at its moment, nothing outside the values, continuous between.
    func testPiecesHitsEveryKeyframeAndStaysBetween() {
        var rng = DHLRandom(32)
        var fails = 0
        for _ in 0..<500 {
            let n = rng.int(2...9)
            var at = (0..<(n - 2)).map { _ in rng.double(0.01, 0.99) }.sorted()
            at = [0] + at + [1]
            if Set(at).count != at.count { continue }
            let keys = at.map { ($0, rng.double(-10, 10)) }
            let lo = keys.map(\.1).min()!, hi = keys.map(\.1).max()!
            for k in keys where abs(CardMotion.pieces(keys, k.0) - k.1) > 1e-9 {
                if fails == 0 { print("DEEP pieces \(keys) at \(k.0) = \(CardMotion.pieces(keys, k.0)), not \(k.1)") }
                fails += 1
            }
            var prev = CardMotion.pieces(keys, -0.5)
            XCTAssertEqual(prev, keys[0].1)
            XCTAssertEqual(CardMotion.pieces(keys, 1.5), keys[n - 1].1)
            for i in 0...2000 {
                let v = CardMotion.pieces(keys, Double(i) / 2000)
                if !v.isFinite || v < lo - 1e-9 || v > hi + 1e-9 { fails += 1 }
                prev = v
            }
            _ = prev
        }
        for keys in [CardMotion.bobX, CardMotion.bobY, CardMotion.bobR, CardKeys.screenKeys, CardKeys.haloKeys, CardKeys.bubbleKeys,
                     CardKeys.bubbleRise, CardKeys.dotKeys, CardKeys.dotRise, CardKeys.footKeys] {
            XCTAssertEqual(keys.first?.0, 0); XCTAssertEqual(keys.last?.0, 1)
            XCTAssertEqual(keys.map(\.0), keys.map(\.0).sorted(), "keyframes in order")
        }
        // Every looping track ends where it starts, so the loop never jumps (the bubble's rise is hidden at its wrap).
        for keys in [CardMotion.bobX, CardMotion.bobY, CardMotion.bobR, CardKeys.screenKeys, CardKeys.haloKeys, CardKeys.bubbleKeys,
                     CardKeys.dotKeys, CardKeys.dotRise, CardKeys.footKeys] {
            XCTAssertEqual(keys.first!.1, keys.last!.1, "a loop ends where it starts: \(keys)")
        }
        XCTAssertEqual(fails, 0)
    }

    /// One frame's change of every drawn value: small for a small step, so no motion ever jumps.
    func continuityFails(_ name: String, _ f: (Double) -> [Double], clocks: [Double], step: Double, limit: Double) -> Int {
        var fails = 0
        for t in clocks {
            let a = f(t), b = f(t + step)
            for (x, y) in zip(a, b) where !x.isFinite || !y.isFinite || abs(x - y) > limit {
                if fails == 0 { print("DEEP \(name) jumps from \(a) at \(t) to \(b) at \(t + step)") }
                fails += 1
                break
            }
        }
        return fails
    }

    func clocks(_ seed: UInt64) -> [Double] {
        var rng = DHLRandom(seed)
        var out = (0..<4000).map { _ in rng.double(0, 2000) } + (0..<500).map { _ in rng.double(0, 1e6) }
        // The moments where cycles turn over.
        for k in 0..<60 {
            for p in [14.3, 3.3, 4.444, 6.667, 1.6, 2.6, 4.0, CardKeys.shakeLength + 1] {
                out += [Double(k) * p - 1e-7, Double(k) * p, Double(k) * p + 1e-7]
            }
        }
        out += [0.3, 0.5, 0.58, 0.6, 0.85, 1.2, 0.95, 3.25, 3.55, 5.6]
        return out.filter { $0 >= 0 }
    }

    /// The hand (card 4) and the lamp (card 6): in their ranges, continuous, periodic, the same every time.
    func testHandAndLampStayInRangeContinuousAndPeriodic() {
        let ts = clocks(33)
        var fails = 0
        for t in ts {
            let h = CardMotion.hand(t)
            func inside(_ x: Double, _ lo: Double, _ hi: Double) -> Bool { x.isFinite && x >= lo - 1e-9 && x <= hi + 1e-9 }
            let ok = inside(h.px, 0, 14) && inside(h.py, -2.06, 0) && inside(h.bx, 0, 0.1) && inside(h.by, -0.9, 0.06) && inside(h.r, -0.65, 0.05)
            if !ok { if fails == 0 { print("DEEP hand(\(t)) = \(h)") }; fails += 1 }
            let l = CardMotion.lampLevel(t)
            if !(l >= -1e-12 && l <= 1 + 1e-12) { if fails == 0 { print("DEEP lampLevel(\(t)) = \(l)") }; fails += 1 }
            if abs(CardMotion.lampLevel(t + 4.444) - l) > 1e-6 { fails += 1 }
            let later = CardMotion.hand(t + 85.8)   // 6 slides of 14.3 s and 26 bobs of 3.3 s
            if abs(later.px - h.px) > 1e-6 || abs(later.by - h.by) > 1e-6 || abs(later.r - h.r) > 1e-6 {
                if fails == 0 { print("DEEP hand(\(t)) \(h) but hand(\(t + 85.8)) \(later)") }
                fails += 1
            }
        }
        fails += continuityFails("hand", { let h = CardMotion.hand($0); return [h.px, h.py, h.bx, h.by, h.r] }, clocks: ts, step: 1e-4, limit: 0.01)
        fails += continuityFails("lamp", { [CardMotion.lampLevel($0)] }, clocks: ts, step: 1e-4, limit: 0.01)
        XCTAssertEqual(fails, 0)
        XCTAssertEqual(CardMotion.hand(123.456), CardMotion.hand(123.456))
    }

    /// Cards 2, 7, 9 and 10: every value in its range and finite over long clocks; 2, 7 and 9 never jump.
    func testCardKeysStayInRangeAndContinuous() {
        let ts = clocks(34)
        var fails = 0
        func check(_ ok: Bool, _ what: @autoclosure () -> String) { if !ok { if fails == 0 { print("DEEP \(what())") }; fails += 1 } }
        // Within a range, allowing for the last bits of rounding.
        func inside(_ x: Double, _ lo: Double, _ hi: Double) -> Bool { x.isFinite && x >= lo - 1e-9 && x <= hi + 1e-9 }
        for t in ts {
            let p = CardKeys.phone(t)
            check(inside(p.screen, 0, 0.95) && inside(p.halo, 0, 0.8) && inside(p.bubble, 0, 1) && inside(p.bubbleDrop, 0, 2)
                  && p.dots.count == 3 && p.dots.allSatisfy { inside($0.opacity, 0.45, 1) && inside($0.lift, -3.4, 0) }, "phone(\(t)) = \(p)")
            let a = CardKeys.footAngle(t)
            check(inside(a, -3, 2.4), "footAngle(\(t)) = \(a)")
            let l = CardKeys.readerLampLevel(t)
            check(inside(l, 0, 1), "readerLampLevel(\(t)) = \(l)")
            let s = CardKeys.armShake(t)
            check(inside(s.theta, -0.3, 0.3) && inside(s.phi, -2, 2), "armShake(\(t)) = \(s)")
            let g = CardKeys.greeting(t)
            check(inside(g.layer, 0, 1) && inside(g.cap, -2, 0) && inside(g.spec, 0, 2) && inside(g.specPatch, 0, 1)
                  && inside(g.glass, 0, 0.35) && inside(g.bandX, -140, 140) && inside(g.viewfinder, 0, 0.25)
                  && inside(g.viewfinderBandX, -280, 280), "greeting(\(t)) = \(g)")
            let ph = CardKeys.phase(t, period: 6.667, delay: -1)
            check(ph >= 0 && ph <= 1, "phase(\(t)) = \(ph)")
        }
        fails += continuityFails("phone", { t in let p = CardKeys.phone(t); return [p.screen, p.halo, p.bubble, p.bubble * p.bubbleDrop] + p.dots.flatMap { [$0.opacity, $0.lift] } },
                                 clocks: ts, step: 1e-4, limit: 0.01)
        fails += continuityFails("foot", { [CardKeys.footAngle($0)] }, clocks: ts, step: 1e-4, limit: 0.01)
        fails += continuityFails("reader lamp", { [CardKeys.readerLampLevel($0)] }, clocks: ts, step: 1e-4, limit: 0.01)
        fails += continuityFails("arm", { let s = CardKeys.armShake($0); return [s.theta, s.phi] }, clocks: ts, step: 1e-4, limit: 0.06)
        fails += continuityFails("greeting turns", { let g = CardKeys.greeting($0); return [g.cap, g.spec, g.layer] }, clocks: ts, step: 1e-4, limit: 0.02)
        XCTAssertEqual(fails, 0)
        // Reduce Motion holds everything still at any time.
        for t in [0.0, 1, 17.3, 1e5] {
            XCTAssertEqual(CardKeys.phone(t, reduced: true), CardKeys.phone(0, reduced: true))
            XCTAssertEqual(CardKeys.footAngle(t, reduced: true), 0)
            XCTAssertEqual(CardKeys.readerLampLevel(t, reduced: true), 1)
            XCTAssertEqual(CardKeys.greeting(t, reduced: true), .rest)
            XCTAssertEqual(CardKeys.armShake(t, reduced: true).theta, 0)
            XCTAssertEqual(CardKeys.latticeLevels(t, reduced: true), Array(repeating: 0, count: CardKeys.latticeCards.count))
        }
    }

    /// Card 3's dots stay on the drawing at every size, are visible and round, and at most three pulses fly at once.
    func testRootDotsStayOnTheDrawing() {
        var rng = DHLRandom(35)
        var fails = 0
        for _ in 0..<60 {
            let w = rng.logUniform(1, 3000), h = rng.logUniform(1, 3000)
            var t = 0.0
            while t < 90 {
                let dots = CardKeys.rootDots(t, w: w, h: h)
                for d in dots where !(d.x >= -1e-9 && d.x <= w * (1 + 1e-12) && d.y >= -1e-9 && d.y <= h * (1 + 1e-12) && d.r > 0 && d.r.isFinite && d.a > 0 && d.a <= 1) {
                    if fails == 0 { print("DEEP rootDots(\(t), w \(w), h \(h)) has \(d)") }
                    fails += 1
                }
                let heads = dots.filter { abs($0.r - 8 * w / 760) < 1e-9 * max(1, w) }.count
                if heads > 3 { fails += 1 }
                t += rng.double(0.05, 1.3)
            }
            XCTAssertEqual(CardKeys.rootDots(5, w: w, h: h, reduced: true).count, 8)
            XCTAssertEqual(CardKeys.rootDots(7.7, w: w, h: h), CardKeys.rootDots(7.7, w: w, h: h))
        }
        for (w, h) in [(0.0, 100.0), (100, 0), (-5, 100), (.nan, 100), (100, .nan)] {
            XCTAssertEqual(CardKeys.rootDots(3, w: w, h: h), [], "\(w)x\(h)")
        }
        XCTAssertEqual(fails, 0)
    }

    /// Card 5 is drawn every frame from the time the card has been open. A frame must cost about the same at fifteen
    /// minutes as in the first seconds; replaying every flash since the card opened makes each frame slower the longer
    /// it stays open (the website steps its flashes frame by frame). Measured as ratios of medians, so a slow machine
    /// (the simulator runner, a sanitizer build) slows both sides alike: a second of frames at 15 minutes against a
    /// second of frames at 5 s, and one frame after the clock jumps 15 minutes (the app back from the background with
    /// the card open, SAN-4) against replaying the card's first two minutes.
    func testLatticeFrameCostDoesNotGrowWhileTheCardStaysOpen() {
        let open = { _ = CardKeys.latticeLevels(-1e9) }
        let draw = { (t: Double) in _ = CardKeys.latticeLevels(t) }
        let early = DeepFrameCost.secondOfFrames(from: 5, open: open, draw)
        let late = DeepFrameCost.secondOfFrames(from: 900, open: open, draw)
        let replay = DeepFrameCost.median { open(); return DeepFrameCost.time { draw(120) } }
        let jump = DeepFrameCost.median { open(); draw(5); return DeepFrameCost.time { draw(900.5) } }
        print(String(format: "DEEP latticeLevels: a second of frames %.2f ms at 5 s, %.2f ms at 15 minutes; one frame after a 15-minute jump %.2f ms, replaying 2 minutes %.2f ms",
                     early * 1000, late * 1000, jump * 1000, replay * 1000))
        XCTAssertLessThan(late, 4 * early + 0.002, "frames at 15 minutes cost \(late / max(early, 1e-9))x those at 5 s")
        XCTAssertLessThan(jump, 2 * replay + 0.001, "one frame after a 15-minute jump replays the whole gap")
        // The levels themselves stay in range all the while.
        for t in stride(from: 0.0, through: 120, by: 0.83) {
            let l = CardKeys.latticeLevels(t)
            XCTAssertEqual(l.count, CardKeys.latticeCards.count)
            XCTAssertTrue(l.allSatisfy { $0 >= 0 && $0 <= 0.8 + 1e-12 }, "at \(t)")
        }
    }

    /// Card 3 likewise replays every pulse since the card opened: frames at 2 hours against frames at 5 s, and one
    /// frame after a day's jump against replaying the first two minutes.
    func testRootPulseFrameCostDoesNotGrowWhileTheCardStaysOpen() {
        let open = { _ = CardKeys.rootDots(-1e9, w: 390, h: 260) }
        let draw = { (t: Double) in _ = CardKeys.rootDots(t, w: 390, h: 260) }
        let early = DeepFrameCost.secondOfFrames(from: 5, open: open, draw)
        let late = DeepFrameCost.secondOfFrames(from: 7200, open: open, draw)
        let replay = DeepFrameCost.median { open(); return DeepFrameCost.time { draw(120) } }
        let jump = DeepFrameCost.median { open(); draw(5); return DeepFrameCost.time { draw(86_405.5) } }
        print(String(format: "DEEP rootDots: a second of frames %.2f ms at 5 s, %.2f ms at 2 hours; one frame after a day's jump %.2f ms, replaying 2 minutes %.2f ms",
                     early * 1000, late * 1000, jump * 1000, replay * 1000))
        XCTAssertLessThan(late, 4 * early + 0.002, "frames at 2 hours cost \(late / max(early, 1e-9))x those at 5 s")
        XCTAssertLessThan(jump, 2 * replay + 0.001, "one frame after a day's jump replays the whole gap")
    }

    /// SAN-4: after the clock jumps (hours in the background with card 3 or 5 open), the next frame starts a fresh
    /// run on a whole 30 s of the clock instead of replaying the gap: the same frame whichever caller drew before,
    /// frames after it carry on from it, and a clock that is not finite draws nothing and returns.
    func testAJumpRestartsTheRunAndEveryCallerAgrees() {
        for jump in [3_600.0, 86_400.0, 3e7] {
            _ = CardKeys.latticeLevels(-1e9); _ = CardKeys.latticeLevels(10)
            let viaCard = CardKeys.latticeLevels(10 + jump)
            XCTAssertEqual(CardKeys.latticeCheckpoint.load { _ in true }?.origin, 10 + jump - (10 + jump).truncatingRemainder(dividingBy: 30))
            _ = CardKeys.latticeLevels(-1e9)
            XCTAssertEqual(CardKeys.latticeLevels(10 + jump), viaCard, "the frame after a \(jump) s jump depends on the clock alone")
            var t = 10 + jump
            for _ in 0..<600 {   // then 10 s at 60 frames a second, each carried on from the last: no restart
                t += 1.0 / 60
                let l = CardKeys.latticeLevels(t)
                XCTAssertTrue(l.allSatisfy { $0 >= 0 && $0 <= 0.8 + 1e-12 })
            }
            XCTAssertEqual(CardKeys.latticeCheckpoint.load { _ in true }?.origin, 10 + jump - (10 + jump).truncatingRemainder(dividingBy: 30))
            XCTAssertEqual(CardKeys.latticeLevels(t).filter { $0 > 0.05 }.count > 0, true, "cards still flash after the jump")

            _ = CardKeys.rootDots(-1e9, w: 390, h: 260); _ = CardKeys.rootDots(10, w: 390, h: 260)
            let roots = CardKeys.rootDots(10 + jump, w: 390, h: 260)
            _ = CardKeys.rootDots(-1e9, w: 390, h: 260)
            XCTAssertEqual(CardKeys.rootDots(10 + jump, w: 390, h: 260), roots)
            XCTAssertNotEqual(CardKeys.rootCheckpoint.load { _ in true }?.origin, 0)
        }
        // Before any jump, frames equal the run from the opening (origin 0), as the checkpoint tests check in full.
        _ = CardKeys.latticeLevels(-1e9)
        for k in 0..<200 { _ = CardKeys.latticeLevels(Double(k) * 0.55) }
        XCTAssertEqual(CardKeys.latticeCheckpoint.load { _ in true }?.origin, 0)
        // Not finite: nothing drawn, and the call returns (an infinite clock used to step for ever).
        XCTAssertEqual(CardKeys.latticeLevels(.infinity), Array(repeating: 0, count: CardKeys.latticeCards.count))
        XCTAssertEqual(CardKeys.latticeLevels(-.infinity), Array(repeating: 0, count: CardKeys.latticeCards.count))
        XCTAssertEqual(CardKeys.rootDots(.infinity, w: 390, h: 260), [])
        XCTAssertEqual(CardKeys.rootDots(.nan, w: 390, h: 260), [])
    }

    /// Card 8's wind under any frame rhythm the app gives it (0 to 0.25 s, the app's clamp): finite, bounded, a frame
    /// of no time changes nothing, and two winds fed alike stay alike.
    func testGustUnderAnyFrameRhythm() {
        var rng = DHLRandom(36)
        var a = Gust(), b = Gust()
        var most = 0.0, mostTilt = 0.0, mostBreath = 0.0, mostApron = 0.0, mostAwning = 0.0
        for _ in 0..<4000 {
            let r = rng.unit()
            let dt = r < 0.15 ? 0 : r < 0.25 ? 0.25 : r < 0.6 ? 1.0 / 60 : r < 0.9 ? 1.0 / 120 : rng.double(0, 0.25)
            if dt == 0 {
                let before = a.state
                a.advance(0)
                XCTAssertEqual(a.state, before, "a frame of no time changes nothing")
            } else {
                a.advance(dt)
            }
            b.advance(dt)
            let s = a.state
            XCTAssertTrue([s.th, s.awA, s.awB, s.phase, s.br, s.ap, s.tilt].allSatisfy(\.isFinite))
            most = max(most, abs(s.th)); mostTilt = max(mostTilt, abs(s.tilt)); mostBreath = max(mostBreath, abs(s.br))
            mostApron = max(mostApron, abs(s.ap)); mostAwning = max(mostAwning, abs(s.awA))
        }
        XCTAssertEqual(a.state, b.state)
        if most >= 2.5 || mostTilt > 0.5 + 1e-9 || mostBreath > 1.9 + 1e-9 || mostApron >= 24 || mostAwning >= 24 {
            print("DEEP gust under random frames: van \(most), tilt \(mostTilt), breath \(mostBreath), apron \(mostApron), awning \(mostAwning)")
        }
        XCTAssertLessThan(most, 2.5); XCTAssertLessThanOrEqual(mostTilt, 0.5 + 1e-9); XCTAssertLessThanOrEqual(mostBreath, 1.9 + 1e-9)
        XCTAssertLessThan(mostApron, 24); XCTAssertLessThan(mostAwning, 24)
    }
}

/// Frame costs for the card-motion tests, as medians, so one slow moment on a shared machine does not fail a test.
enum DeepFrameCost {
    static func time(_ f: () -> Void) -> Double { let s = Date(); f(); return Date().timeIntervalSince(s) }

    /// The median of five measurements.
    static func median(_ measure: () -> Double) -> Double {
        let xs = (0..<5).map { _ in measure() }.sorted()
        return xs[xs.count / 2]
    }

    /// The median cost of one second of frames (60 a second) over five seconds from `from`, the card opened and then
    /// drawn every half second up to `from` (each frame carrying on from the last, as on screen).
    static func secondOfFrames(from: Double, open: () -> Void, _ draw: (Double) -> Void) -> Double {
        open()
        var t = 0.0
        while t < from { draw(t); t += 0.5 }
        var second = from - 1
        return median {
            second += 1
            return time { for k in 0..<60 { draw(second + Double(k) / 60) } }
        }
    }
}
