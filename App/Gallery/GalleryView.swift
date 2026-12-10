import SwiftUI
import AMCore

/// The gallery: rows in the curator's order, each filling the width at one height, never cropped;
/// an even number of columns so the Duo's fold falls between two (mock round 8).
struct GalleryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let pictures = model.index?.pictures.filter { $0.retired == nil } ?? []
        let byID = Dictionary(pictures.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        // Width from a GeometryReader, not from state (see HomeView: that feedback hung the iPhone).
        GeometryReader { g in
            let width = g.size.width.rounded()
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(Array(GalleryGrid.rows(pictures, width: Double(width)).enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 2) {
                            ForEach(row.pictureIDs, id: \.self) { id in
                                if let p = byID[id] {
                                    Button { model.presentedPicture = PictureTarget(pictureID: id) } label: {
                                        StoredImage(url: p.smallFile, tint: Color(css: p.colour)?.opacity(0.25) ?? Theme.tint, alt: p.title)
                                            .frame(width: CGFloat(row.height * p.aspect), height: CGFloat(row.height))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(p.title)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
