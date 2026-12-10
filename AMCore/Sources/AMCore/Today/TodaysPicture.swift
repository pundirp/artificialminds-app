import Foundation

/// Today's picture (outside/NOTES.md, "The rule for today's picture").
///
/// With a published rotation: `ids[(days from start to the reader's local date) mod count]`, the
/// day changing at the reader's local midnight. Until the website publishes `rotation`, the
/// mock's rule stands in: the pictures in published order shuffled by mulberry32 with seed
/// 20260101, counted from 1 January 2026, which gives exactly the order the testers have seen.
public enum TodaysPicture {
    public static let fallbackSeed: UInt32 = 20260101
    public static let fallbackStart = PieceDate(year: 2026, month: 1, day: 1)

    /// The rotation to use: the published one, else the stand-in from the pictures' order.
    public static func rotation(for index: ContentIndex) -> Rotation? {
        if let r = index.rotation, !r.ids.isEmpty { return r }
        let pics = index.pictures.filter { $0.retired == nil }
        guard !pics.isEmpty else { return nil }
        return Rotation(start: fallbackStart, ids: shuffled(pics.map(\.id), seed: fallbackSeed))
    }

    /// The picture id for a calendar day.
    public static func id(on day: PieceDate, rotation: Rotation) -> String {
        let n = rotation.ids.count
        let d = dayNumber(day) - dayNumber(rotation.start)
        return rotation.ids[((d % n) + n) % n]
    }

    /// The picture for the reader's today, by their own calendar and time zone.
    public static func today(index: ContentIndex, now: Date = Date(), calendar: Calendar = .current) -> Picture? {
        guard let r = rotation(for: index) else { return nil }
        let day = localDay(now, calendar: calendar)
        let want = id(on: day, rotation: r)
        if let p = index.pictures.first(where: { $0.id == want }) { return p }
        // An id the pictures do not hold (retired between files): the next one in the order that exists.
        let ids = r.ids
        guard let at = ids.firstIndex(of: want) else { return nil }
        for i in 1..<max(ids.count, 2) {
            let id = ids[(at + i) % ids.count]
            if let p = index.pictures.first(where: { $0.id == id }) { return p }
        }
        return nil
    }

    public struct Entry: Sendable, Equatable {
        public var date: Date
        public var day: PieceDate
        public var pictureID: String
    }

    /// The widget's timeline: the next `count` local midnights (the first entry is now).
    public static func timeline(index: ContentIndex, from now: Date = Date(), count: Int = 7,
                                calendar: Calendar = .current) -> [Entry] {
        guard let r = rotation(for: index) else { return [] }
        var out: [Entry] = []
        let startOfToday = calendar.startOfDay(for: now)
        for i in 0..<count {
            guard let midnight = calendar.date(byAdding: .day, value: i, to: startOfToday) else { break }
            let day = localDay(midnight, calendar: calendar)
            out.append(Entry(date: i == 0 ? now : midnight, day: day, pictureID: id(on: day, rotation: r)))
        }
        return out
    }

    public static func localDay(_ date: Date, calendar: Calendar) -> PieceDate {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        return PieceDate(year: c.year!, month: c.month!, day: c.day!)
    }

    /// Days since 1970-01-01 for a calendar date (proleptic Gregorian, no time zone).
    public static func dayNumber(_ d: PieceDate) -> Int {
        // Howard Hinnant's days_from_civil.
        let y = d.month <= 2 ? d.year - 1 : d.year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let mp = (d.month + 9) % 12
        let doy = (153 * mp + 2) / 5 + d.day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }

    /// The mock's shuffle, bit for bit: Fisher-Yates driven by mulberry32.
    public static func shuffled<T>(_ items: [T], seed: UInt32) -> [T] {
        var a = items
        var state = seed
        func next() -> Double {
            state = state &+ 0x6D2B79F5
            var t = (state ^ (state >> 15)) &* (1 | state)
            t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
            return Double(t ^ (t >> 14)) / 4294967296.0
        }
        var i = a.count - 1
        while i > 0 {
            let j = Int(next() * Double(i + 1))
            a.swapAt(i, j)
            i -= 1
        }
        return a
    }
}
