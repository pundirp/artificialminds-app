import SwiftUI
import Photos
import AMCore

/// The picture viewer: one picture at a time, zoom, the name and the "i", Share, Copy link and
/// Save to Photos (add-only permission). Close goes back to where the reader was.
struct PictureViewer: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var startID: String
    @State private var current: String = ""
    @State private var showNote = false

    var body: some View {
        let pictures = model.index?.pictures.filter { $0.retired == nil } ?? []
        NavigationStack {
            TabView(selection: $current) {
                ForEach(pictures) { p in
                    ZoomablePicture(picture: p).tag(p.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .background(Theme.paper)
            .safeAreaInset(edge: .bottom) {
                if let p = pictures.first(where: { $0.id == current }) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("\u{201C}\(p.title)\u{201D}").font(Theme.serif(19).italic()).foregroundStyle(Theme.ink)
                            Button { showNote.toggle() } label: { Image(systemName: "info.circle") }
                                .foregroundStyle(Color(hex: 0x8A8A8A))
                                .accessibilityLabel(Text("About this picture"))   // Draft words: for the owner's approval.
                        }
                        if showNote, let note = p.note { Text(note).font(Theme.serif(16)).foregroundStyle(Theme.inkSoft) }
                    }
                    .padding(.horizontal, Layout.side)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.paper)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(Words.close) { dismiss() }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if let p = pictures.first(where: { $0.id == current }), let link = p.url {
                        ShareLink(item: link) { Image(systemName: "square.and.arrow.up") }
                            .accessibilityLabel(Words.share)
                        Menu {
                            Button(Words.copyLink) { UIPasteboard.general.url = link }
                            Button("Save to Photos") { save(p) }   // Draft words: for the owner's approval.
                        } label: { Image(systemName: "ellipsis") }
                    }
                }
            }
        }
        .onAppear { current = startID }
    }

    private func save(_ p: Picture) {
        Task {
            guard let fetcher = model.fetcher, let f = try? await fetcher.file(p.file, expected: nil),
                  let image = UIImage(data: f.data) else { return }
            // Add-only: asks for NSPhotoLibraryAddUsageDescription, never for reading the library.
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else { return }
            try? await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
        }
    }
}

struct ZoomablePicture: View {
    var picture: Picture
    @State private var scale: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        StoredImage(url: picture.file(atLeast: 1200), tint: Color(css: picture.colour)?.opacity(0.25) ?? Theme.tint,
                    contentMode: .fit, alt: picture.title)
            .aspectRatio(picture.aspect, contentMode: .fit)
            .scaleEffect(scale * pinch)
            .gesture(MagnifyGesture().updating($pinch) { v, s, _ in s = v.magnification }
                .onEnded { v in scale = min(4, max(1, scale * v.magnification)) })
            .onTapGesture(count: 2) { withAnimation { scale = scale > 1 ? 1 : 2.5 } }
            .padding(.horizontal, 8)
            .accessibilityElement()
            .accessibilityLabel(picture.title)
            .accessibilityAddTraits(.isImage)
    }
}
