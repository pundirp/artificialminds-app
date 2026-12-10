import SwiftUI
import AMCore

/// A picture from the site, read from the device's store first (the same path the reader uses).
/// It sits in a box of its own size and average colour and fades in over it, so nothing jumps
/// when it arrives (mock round 7, "Fast and never blank").
struct StoredImage: View {
    @Environment(AppModel.self) private var model
    var url: URL?
    var hash: String? = nil
    var tint: Color = Theme.tint
    var contentMode: ContentMode = .fill
    var alt: String = ""

    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        // The tint takes the box it is given and the picture is laid over it, so a filling picture
        // is cut to the box. (As a ZStack, a filling picture made the box itself grow past its frame
        // and spill over the next rows: Home's bands and Latest, CI run 2.)
        tint
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: contentMode)
                        .transition(.opacity.animation(.easeOut(duration: Motion.pictureFadeIn)))
                        .accessibilityHidden(alt.isEmpty)
                }
            }
            .clipped()
            .accessibilityLabel(alt.isEmpty ? Text("") : Text(alt))
            .task(id: url) { await load() }
    }

    private func load() async {
        guard let url, let fetcher = model.fetcher else { return }
        do {
            let f = try await fetcher.file(url, expected: hash)
            // Decoded off the main thread; a 600 px picture decodes in a few milliseconds.
            let img = await Task.detached(priority: .userInitiated) { UIImage(data: f.data)?.preparingForDisplay() }.value
            withAnimation(.easeOut(duration: Motion.pictureFadeIn)) { image = img }
        } catch {
            failed = true
        }
    }
}
