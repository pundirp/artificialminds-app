import WidgetKit
import SwiftUI
import AMCore

/// The Still Point widget (Widget/README.md): one picture from the Still Point Gallery each day, changing at the reader's
/// local midnight. A tap opens the app's viewer at that picture through its lasting address. The kind keeps its old name, so
/// that a widget already on a Home Screen changes by itself.
@main
struct ArtificialMindsWidgets: WidgetBundle {
    var body: some Widget { TodaysPictureWidget() }
}

struct TodaysPictureWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodaysPicture", provider: TodayProvider()) { entry in
            TodayView(entry: entry)
                .containerBackground(TodayView.gray, for: .widget)
                .widgetURL(entry.link)
        }
        .configurationDisplayName(Words.widgetName)
        .description(Words.widgetDescription)
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge])
        .contentMarginsDisabled()
    }
}

struct TodayProvider: TimelineProvider {
    /// While the system waits for the first days it draws this one, grayed out.
    func placeholder(in context: Context) -> TodayEntry { WidgetData.opening(WidgetData.kind(context.family), size: context.displaySize) }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        let kind = WidgetData.kind(context.family), size = context.displaySize
        // The list where people add widgets always begins with the same quiet picture (WidgetFirstDay).
        completion(context.isPreview ? WidgetData.opening(kind, size: size) : WidgetData.entries(kind, size: size, count: 1).first ?? .placeholder)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let kind = WidgetData.kind(context.family), size = context.displaySize
        guard !context.isPreview else {
            return completion(Timeline(entries: [WidgetData.opening(kind, size: size)], policy: .never))
        }
        WidgetFirstDay.begin(now: FastClock.seen(Date()))               // the widget stands on a Home Screen
        let entries = WidgetData.entries(kind, size: size)
        // New days are asked for at each midnight, well inside the system's budget. When the system is late, the days in hand
        // go on: two more on the large ones, six on the small ones.
        completion(Timeline(entries: entries.isEmpty ? [.placeholder] : entries,
                            policy: entries.count > 1 ? .after(entries[1].date) : .after(Date().addingTimeInterval(3600))))
    }
}
