import Foundation

/// Scratch, never merge: a day lasts 75 s here, so that ten midnights pass in one walk. Day 0 begins at BASE and is that moment's own date.
public enum FastClock {
    public static let base = Date(timeIntervalSince1970: 1798587150), day: Double = 75
    private static var start: Date { Calendar.current.startOfDay(for: base) }
    public static func seen(_ real: Date) -> Date { start.addingTimeInterval(real.timeIntervalSince(base) * 86400 / day) }
    public static func real(_ seen: Date) -> Date { base.addingTimeInterval(seen.timeIntervalSince(start) * day / 86400) }
}
