import SwiftUI
import WidgetKit
import AMCore

/// UI tests only (`-uiTestingWidgets`): the Today's picture widget's own view (Widget/TodayViews.swift) drawn at the
/// three sizes it offers, on a home-screen grey, from what the app keeps. The simulator cannot be made to place a
/// widget on its home screen from a test, so this is the nearest picture of the widget CI can take (NOTES, sitting 4).
struct WidgetPreview: View {
    @Environment(AppModel.self) private var model
    @State private var entry: TodayEntry?

    var body: some View {
        GeometryReader { g in
            // The system's widget sizes on a 402-point iPhone, scaled to the screen: small 170, medium 364 x 170,
            // large 364 x 382.
            let k = min(1.4, (g.size.width - 32) / 364)
            ScrollView {
                VStack(spacing: 22) {
                    Text(Words.todaysPicture).font(.system(size: 15, weight: .semibold)).foregroundStyle(.secondary)
                    tile(.systemSmall, CGSize(width: 170 * k, height: 170 * k), "small")
                    tile(.systemMedium, CGSize(width: 364 * k, height: 170 * k), "medium")
                    tile(.systemLarge, CGSize(width: 364 * k, height: 382 * k), "large")
                    if let e = entry { Text("\u{201C}\(e.title)\u{201D}").font(.footnote).foregroundStyle(.secondary) }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            }
        }
        .background(Color(red: 0.88, green: 0.89, blue: 0.91).ignoresSafeArea())
        .task {
            WidgetData.supportOverride = AppPaths.support
            // The picture may not be kept yet on a fresh simulator: wait for the app's keeping to bring it.
            for _ in 0..<40 {
                if let e = WidgetData.entries(count: 1).first, e.image != nil { entry = e; return }
                try? await Task.sleep(for: .milliseconds(500))
            }
            entry = WidgetData.entries(count: 1).first ?? .placeholder
        }
    }

    private func tile(_ family: WidgetFamily, _ size: CGSize, _ id: String) -> some View {
        Group {
            if let entry {
                TodayView(entry: entry, familyOverride: family)
            } else {
                Color(red: 0.93, green: 0.92, blue: 0.90)
            }
        }
        .frame(width: size.width, height: size.height)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
        .accessibilityIdentifier("widget-\(id)")
    }
}
