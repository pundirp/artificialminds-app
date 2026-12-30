import Foundation

/// The folder that the app and its widget share, and what the widget leaves there for the app.
public enum SharedFolder {
    public static let group = "group.org.artificial-minds.shared"

    /// Where both keep things. The app sets it at its start, since a build without the group (a simulator, a test) has a
    /// folder of its own.
    nonisolated(unsafe) public static var support: URL? = {
        #if canImport(Darwin)
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent("Library/Application Support/ArtificialMinds", isDirectory: true)
        #else
        nil
        #endif
    }()
}

/// The day on which this person put the widget on a Home Screen for the first time. On that day it shows Before It Falls
/// (`TodaysPicture.opening`), a quiet picture to begin with, and so does the app.
///
/// The widget writes the day down once, for good: a second widget, or one taken off and added again, does not begin anew.
/// The day goes with the shared folder when the app is deleted.
public enum WidgetFirstDay {
    private static func file(_ folder: URL) -> URL { folder.appendingPathComponent("widget-first-day.txt") }

    /// The day, or nil when no widget was ever added.
    public static var kept: PieceDate? { kept(in: SharedFolder.support) }

    public static func kept(in folder: URL?) -> PieceDate? {
        guard let folder, let text = try? String(contentsOf: file(folder), encoding: .utf8),
              let day = PieceDate(text), day.precision == .day else { return nil }
        return day
    }

    /// Called when the system asks for the days of a widget that stands on a Home Screen. A day that is written down stays,
    /// also when it cannot be read just now (a phone that has not been unlocked since it started).
    public static func begin(now: Date = Date(), calendar: Calendar = .current, in folder: URL? = SharedFolder.support) {
        guard let folder, !FileManager.default.fileExists(atPath: file(folder).path) else { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? Data(TodaysPicture.localDay(now, calendar: calendar).description.utf8).write(to: file(folder), options: .atomic)
    }
}
