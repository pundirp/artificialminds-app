import SwiftUI
import AMCore

/// Latest: every piece by date under month headings, "New" since the last visit, undated last.
struct LatestView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("latestLastVisit") private var lastVisitText = ""
    @State private var sections: [LatestSection] = []

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(Array(sections.enumerated()), id: \.offset) { _, section in
                    if let h = section.heading {
                        SmallCapsLabel(text: h).padding(.top, 24).padding(.bottom, 6)
                            .accessibilityAddTraits(.isHeader)
                    } else {
                        Rectangle().fill(Theme.hair).frame(height: 1).padding(.top, 24)
                    }
                    ForEach(Array(section.rows.enumerated()), id: \.element.id) { i, row in
                        if i > 0 { Rectangle().fill(Theme.hair).frame(height: 1) }
                        LatestRow(row: row)
                    }
                }
            }
            .padding(.horizontal, Layout.side)
            .padding(.bottom, 24)
        }
        .onAppear {
            guard let index = model.index else { return }
            sections = LatestList.sections(index, lastVisit: PieceDate(lastVisitText))
        }
        .onDisappear {
            lastVisitText = TodaysPicture.localDay(Date(), calendar: .current).description
        }
    }
}

struct LatestRow: View {
    @Environment(AppModel.self) private var model
    var row: LatestSection.Row
    @State private var kept = true

    var body: some View {
        Button {
            if model.online || kept { model.go(LinkRouter(index: model.index!).route(row.piece.url)) }
        } label: {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    if row.isNew { SmallCapsLabel(text: Words.new, color: Theme.red) }
                    else if row.isUpdated { SmallCapsLabel(text: Words.updated) }
                    // The title in the website's lines: the second line in the softer ink, as the mock sets
                    // "Same Camera, New Lens" over "LoRA Fine-Tuning".
                    if let lines = model.homeArt.lines(for: row.piece.url) {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(lines.enumerated()), id: \.offset) { i, l in
                                Text(l.text).font(Theme.serif(21, relativeTo: .title3))
                                    .foregroundStyle(i == 0 ? Theme.ink : Theme.inkSoft)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    } else {
                        Text(row.piece.title).font(Theme.serif(21, relativeTo: .title3)).foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let pic = row.piece.listPicture {
                    StoredImage(url: pic.url, alt: "").frame(width: 112, height: 84).accessibilityHidden(true)
                }
            }
            .padding(.vertical, 18)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(Availability.of(isKept: kept, online: model.online) == .setBack ? Availability.setBackOpacity : 1)
        .task(id: model.online) { kept = await model.isKept(row.piece) }
    }
}
