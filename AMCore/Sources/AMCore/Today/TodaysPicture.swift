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
    /// Before It Falls: what the widget shows in the list where people add it, and on its first day (WidgetFirstDay).
    public static let opening = "before-it-falls"

    /// The rotation to use: the published one, else the stand-in from the pictures' order.
    public static func rotation(for index: ContentIndex) -> Rotation? {
        if let r = index.rotation, !r.ids.isEmpty { return r }
        let pics = index.pictures.filter { isShown($0, in: index) }
        guard !pics.isEmpty else { return nil }
        return Rotation(start: fallbackStart, ids: shuffled(pics.map(\.id), seed: fallbackSeed))
    }

    /// The picture id for a calendar day.
    public static func id(on day: PieceDate, rotation: Rotation) -> String {
        let n = rotation.ids.count
        let d = dayNumber(day) - dayNumber(rotation.start)
        return rotation.ids[((d % n) + n) % n]
    }

    /// The picture for the reader's today, by their own calendar and time zone. `posters`: the pictures that the widget has
    /// posters for. `firstDay`: the widget's first day here. The app and the widget both leave the two at what the build
    /// carries and at what is written down, so that they show the same one.
    public static func today(index: ContentIndex, now: Date = Date(), calendar: Calendar = .current,
                             posters: Set<String>? = WidgetPosters.bundledIDs, firstDay: PieceDate? = WidgetFirstDay.kept) -> Picture? {
        guard let r = rotation(for: index) else { return nil }
        return picture(on: localDay(now, calendar: calendar), rotation: r, index: index, posters: posters, firstDay: firstDay)
    }

    /// Whether a picture may be shown: not retired by its own date, and not in the index's top-level `retired`
    /// list (app-json-v1: "pictures taken out of the gallery; the app drops them").
    public static func isShown(_ picture: Picture, in index: ContentIndex) -> Bool {
        picture.retired == nil && !index.retired.contains { $0.id == picture.id }
    }

    /// The picture shown on a calendar day: the rotation's id, else, when the pictures do not hold it or it is
    /// retired (taken out between files), the next one in the order that can be shown. A picture that has no poster yet
    /// (it came with a new list, before the build that brings its posters) gives way to the next one that has. When no
    /// picture has one, posters are not asked for. The app and the widget both go through here, so they always agree.
    ///
    /// On the widget's first day it is `opening`, while the gallery has it. When the order has it on the day after, that day shows
    /// the picture that the first day pushed aside, so nothing comes twice running and nothing is lost.
    static func picture(on day: PieceDate, rotation r: Rotation, index: ContentIndex, posters: Set<String>?, firstDay: PieceDate?) -> Picture? {
        let since = firstDay.map { dayNumber(day) - dayNumber($0) }
        let begins = since == 0 || since == 1 ? openingPicture(index: index, posters: posters) : nil
        if since == 0, let begins { return begins }
        let want = id(on: day, rotation: r)
        let ids = r.ids
        guard let at = ids.firstIndex(of: want) else { return nil }
        func next(_ asked: Set<String>?, but shown: String? = nil) -> Picture? {
            for i in 0..<ids.count {
                let id = ids[(at + i) % ids.count]
                if id == shown || asked?.contains(id) == false { continue }
                if let p = index.pictures.first(where: { $0.id == id && isShown($0, in: index) }) { return p }
            }
            return nil
        }
        let shared = next(posters) ?? next(nil)
        guard let first = begins?.id, let firstDay, shared?.id == first else { return shared }
        let aside = picture(on: firstDay, rotation: r, index: index, posters: posters, firstDay: nil)
        return aside?.id == first ? next(posters, but: first) ?? shared : aside
    }

    /// The picture that the widget begins with, or nil when it has left the gallery or has no poster.
    public static func openingPicture(index: ContentIndex, posters: Set<String>? = WidgetPosters.bundledIDs) -> Picture? {
        guard posters?.contains(opening) != false else { return nil }
        return index.pictures.first { $0.id == opening && isShown($0, in: index) }
    }

    public struct Entry: Sendable, Equatable {
        public var date: Date
        public var day: PieceDate
        public var pictureID: String
    }

    /// The widget's timeline: the next `count` local midnights (the first entry is now).
    public static func timeline(index: ContentIndex, from now: Date = Date(), count: Int = 7,
                                calendar: Calendar = .current, posters: Set<String>? = WidgetPosters.bundledIDs,
                                firstDay: PieceDate? = WidgetFirstDay.kept) -> [Entry] {
        guard let r = rotation(for: index) else { return [] }
        var out: [Entry] = []
        let startOfToday = calendar.startOfDay(for: now)
        for i in 0..<count {
            // Whole days added to a day that began at 01:00 (its midnight skipped by a clock change) land at
            // 01:00; the start of that later day is its real midnight, when today() changes.
            guard let later = calendar.date(byAdding: .day, value: i, to: startOfToday) else { break }
            let midnight = calendar.startOfDay(for: later)
            let date = i == 0 ? now : midnight
            let day = localDay(date, calendar: calendar)
            // The picture today() shows then (a missing or retired id moves on to the next), else the bare id.
            let pick = picture(on: day, rotation: r, index: index, posters: posters, firstDay: firstDay)?.id ?? id(on: day, rotation: r)
            out.append(Entry(date: date, day: day, pictureID: pick))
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
