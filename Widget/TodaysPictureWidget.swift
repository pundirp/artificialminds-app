import WidgetKit
import SwiftUI
import AMCore

/// Today's picture (outside/NOTES.md): one picture from the Still Point Gallery each day, changing
/// at the reader's local midnight; a timeline of the next 7 midnights; a tap opens the app's viewer
/// at that picture through its lasting address. Sizes in 1.0: small, medium, large.
@main
struct ArtificialMindsWidgets: WidgetBundle {
    var body: some Widget { TodaysPictureWidget() }
}

struct TodaysPictureWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodaysPicture", provider: TodayProvider()) { entry in
            TodayView(entry: entry)
                .containerBackground(.white, for: .widget)
                .widgetURL(entry.link)
        }
        .configurationDisplayName(Words.todaysPicture)
        .description(Words.todaysPictureDescription)
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(WidgetData.entries(count: 1, box: context.displaySize).first ?? .placeholder)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        // Reload after the last entry: about once a week, well inside the system's budget.
        let entries = WidgetData.entries(count: 7, box: context.displaySize)
        completion(Timeline(entries: entries.isEmpty ? [.placeholder] : entries, policy: .atEnd))
    }
}

