import SwiftUI
import Photos
import AMCore

/// The picture viewer, as the mock has it: the picture is the focus, on white, with the model's name drawn on it
/// as the website's viewer does. The name of the picture, the "i" for its note and the dots for its options sit
/// under it, never on it; then the arrows to the pictures either side and "1 of 99" with the line that shows where
/// this picture is in the collection. Swipe between pictures; pinch and double tap to zoom. Close at the top right.
struct PictureViewer: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var startID: String
    @State private var current: String = ""
    @State private var showNote = false

    var body: some View {
        let pictures = model.index?.pictures.filter { $0.retired == nil } ?? []
        let i = pictures.firstIndex { $0.id == current } ?? 0
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 22, weight: .regular)).foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Words.close)
            }
            .padding(.horizontal, 12)
            .frame(height: 56)

            TabView(selection: $current) {
                ForEach(pictures) { p in
                    ZoomablePicture(picture: p).tag(p.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .onChange(of: current) { _, _ in showNote = false }

            if pictures.indices.contains(i) {
                let p = pictures[i]
                VStack(spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\u{201C}\(p.title)\u{201D}")
                            .font(Theme.serif(20, relativeTo: .title3).italic())
                            .foregroundStyle(Theme.inkSoft)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity)
                        if p.note != nil {
                            Button { withAnimation(.easeOut(duration: 0.2)) { showNote.toggle() } } label: {
                                Image(systemName: "info.circle").font(.system(size: 13)).foregroundStyle(Theme.grey)
                                    .frame(width: 44, height: 44).contentShape(Rectangle())
                            }
                            .accessibilityLabel(Text("About this picture"))   // Draft words: for the owner's approval.
                        }
                        Menu {
                            if let link = p.url {
                                ShareLink(item: link) { Label(Words.share, systemImage: "square.and.arrow.up") }
                                Button { UIPasteboard.general.url = link } label: { Label(Words.copyLink, systemImage: "link") }
                            }
                            Button { save(p) } label: { Label("Save to Photos", systemImage: "square.and.arrow.down") }   // Draft words.
                        } label: {
                            Image(systemName: "ellipsis").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.inkSoft)
                                .frame(width: 44, height: 44).contentShape(Rectangle())
                        }
                        .accessibilityLabel(Text("More"))
                    }
                    .padding(.horizontal, 12)
                    if showNote, let note = p.note {
                        ScrollView {
                            Text(note).font(Theme.serif(16)).lineSpacing(4).foregroundStyle(Theme.inkSoft)
                                .frame(maxWidth: 640, alignment: .leading)
                                .padding(.horizontal, CGFloat(Layout.side))
                        }
                        .frame(maxHeight: 160)
                    }
                    HStack {
                        arrow(to: i > 0 ? pictures[i - 1] : nil, number: i, systemImage: "arrow.left")
                        Spacer()
                        arrow(to: i + 1 < pictures.count ? pictures[i + 1] : nil, number: i + 2, systemImage: "arrow.right")
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 56)
                    Place(index: i, count: pictures.count)
                        .padding(.horizontal, CGFloat(Layout.side))
                        .padding(.bottom, 8)
                }
                .frame(maxWidth: 760)
            }
        }
        .background(Theme.paper.ignoresSafeArea())
        .onAppear { if current.isEmpty { current = startID } }
    }

    @ViewBuilder
    private func arrow(to p: Picture?, number: Int, systemImage: String) -> some View {
        if let p {
            Button { withAnimation { current = p.id } } label: {
                VStack(spacing: 5) {
                    Image(systemName: systemImage).font(.system(size: 17, weight: .light))
                    Text("\(number)").font(Theme.serif(15))
                }
                .foregroundStyle(Theme.ink)
                .frame(width: 52, height: 52)
            }
            .accessibilityLabel(Text("Picture \(number)"))
        } else {
            Color.clear.frame(width: 52, height: 52)
        }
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

/// "1 of 99" and the line with the mark where this picture is (the mock's slider, shown, not dragged yet).
private struct Place: View {
    var index: Int
    var count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { g in
                let x = count > 1 ? g.size.width * CGFloat(index) / CGFloat(count - 1) : 0
                ZStack(alignment: .leading) {
                    Rectangle().fill(Theme.hair).frame(height: 1).offset(y: 3)
                    Image(systemName: "triangle.fill").font(.system(size: 8)).foregroundStyle(Theme.ink)
                        .offset(x: x - 4, y: -2)
                }
            }
            .frame(height: 10)
            .accessibilityHidden(true)
            HStack(spacing: 0) {
                Text("\(index + 1)").font(Theme.serif(15)).foregroundStyle(Theme.red)
                Text(" of \(count)").font(Theme.serif(15).lowercaseSmallCaps()).foregroundStyle(Theme.grey)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

struct ZoomablePicture: View {
    var picture: Picture
    @State private var scale: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        StoredImage(url: picture.file(atLeast: 1200), tint: Color(css: picture.colour)?.opacity(0.12) ?? Theme.tint,
                    contentMode: .fit, alt: picture.title, fallback: picture.file)
            .aspectRatio(picture.aspect, contentMode: .fit)
            .overlay(alignment: .bottomTrailing) {
                if let maker = picture.maker, !maker.isEmpty {
                    MakerMark(text: maker, size: 10.5, style: GalleryMarks.style(for: picture.id)).padding(.trailing, 12).padding(.bottom, 10)
                }
            }
            .scaleEffect(scale * pinch)
            .gesture(MagnifyGesture().updating($pinch) { v, s, _ in s = v.magnification }
                .onEnded { v in scale = min(4, max(1, scale * v.magnification)) })
            .onTapGesture(count: 2) { withAnimation { scale = scale > 1 ? 1 : 2.5 } }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 12)
            .accessibilityElement()
            .accessibilityLabel(picture.title)
            .accessibilityAddTraits(.isImage)
    }
}
