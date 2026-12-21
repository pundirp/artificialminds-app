import SwiftUI
import AMCore

/// Addresses that answered 404 (or gave no picture) in this session, so a tile goes straight to its fallback the
/// next time it is drawn. The website's smaller gallery sizes are listed in the index before they are published
/// (sitting 3): the original file stands in until they are live, and the app gets better by itself when they are.
@MainActor
enum MissingPictures {
    static var urls = Set<URL>()
}

/// A response that cannot supply a picture is different from a missing connection.
/// Keep the viewer and Save to Photos on the same failure wording.
enum PictureLoadFailure {
    case connection, response, full

    mutating func record(_ error: any Error) {
        // Storage failure takes priority across all attempted alternatives.
        switch error {
        case StoreError.full: self = .full
        case NetError.status(_), NetError.other("Invalid image response"), NetError.other("empty answer"):
            if self != .full { self = .response }
        default: break
        }
    }

    func message(fallback: String) -> String {
        switch self {
        case .full: Words.deviceFull
        case .response: Words.didNotLoad
        case .connection: fallback
        }
    }
}

/// One state for the grid's warning and its positive decoded-image test control.
enum GalleryTileState: Equatable {
    case loading, loaded, failed(String)

    var failure: String? {
        if case .failed(let message) = self { return message }
        return nil
    }
}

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
    /// Tried when `url` is missing on the site or is not a picture (the original file of a gallery picture).
    var fallback: URL? = nil
    /// Tried after `fallback`: the gallery's small copy for the viewer, which is kept on the device (blind C-06).
    var moreFallbacks: [URL] = []
    /// Shown in the box, instead of nothing, when no address gave a picture (the viewer offline: blind C-06).
    var failedText: String? = nil
    /// A copy already on the device (the gallery's small copy), drawn at once while `url` comes from the network, so the
    /// viewer is never blank while it waits (step 4, F21: opened from the widget, white for 10 s). Never fetched.
    var standIn: URL? = nil
    /// Compact Gallery tiles announce a failed load on the picture button.
    var tileState: Binding<GalleryTileState>? = nil

    @State private var image: UIImage?
    @State private var loadedURL: URL?
    @State private var failure: String?

    var body: some View {
        // The tint takes the box it is given and the picture is laid over it, so a filling picture
        // is cut to the box. (As a ZStack, a filling picture made the box itself grow past its frame
        // and spill over the next rows: Home's bands and Latest, CI run 2.)
        // The tint holds the place only until the picture is in: a picture with clear parts (the manor's sky)
        // must show the paper through them, not the tint (sitting 6).
        (image == nil ? tint : Color.clear)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: contentMode)
                        // Artwork keeps its colours under Smart Invert (hunt app-review-5): every picture the app
                        // draws (gallery, viewer, Home, Latest, the reader's cover) comes through here.
                        .accessibilityIgnoresInvertColors()
                        .transition(.opacity.animation(.easeOut(duration: Motion.pictureFadeIn)))
                        .accessibilityHidden(alt.isEmpty)
                }
            }
            .overlay {
                if image == nil, let failure {
                    Text(failure).font(Theme.serif(17)).foregroundStyle(Theme.inkSoft)
                        .multilineTextAlignment(.center).padding(16)
                        .accessibilityIdentifier("picture-failed")
                }
            }
            .clipped()
            .accessibilityLabel(alt.isEmpty ? Text("") : Text(alt))
            // Tried again when the connection comes back, so a picture that failed offline arrives by itself.
            .task(id: LoadKey(url: url, online: model.online)) { await load() }
    }

    private struct LoadKey: Equatable { var url: URL?; var online: Bool }

    private func load() async {
        guard !Task.isCancelled, let fetcher = model.fetcher else { return }
        // Loaded already, or loaded from the stand-in because the address is known to be missing (review S-31).
        if image != nil, loadedURL == url || url.map({ MissingPictures.urls.contains($0) }) == true { return }
        if let tileState, tileState.wrappedValue != .loading { tileState.wrappedValue = .loading }
        // The stand-in first, from the device only, if nothing is drawn yet.
        if image == nil, let s = standIn, s != url, !TestSwitch.old("F21"), let f = await fetcher.localFile(s) {
            let data = f.data
            if let img = await Task.detached(priority: .userInitiated, operation: { UIImage(data: data)?.preparingForDisplay() }).value {
                if Task.isCancelled { return }
                image = img
                loadedURL = s
            }
        }
        var tries: [(URL, String?)] = []
        var reason = PictureLoadFailure.connection
        // The hash the index lists for the address, when the caller gives none: a picture replaced on the site under
        // the same name then arrives, as a page does (follow the site, 1b). Unlisted, the copy on the device answers.
        if let url, !MissingPictures.urls.contains(url) { tries.append((url, hash ?? model.listedHash(url))) }
        if let fallback, fallback != url { tries.append((fallback, model.listedHash(fallback))) }
        for u in moreFallbacks where u != url && u != fallback { tries.append((u, model.listedHash(u))) }
        for (u, h) in tries {
            if Task.isCancelled { return }
            do {
                let f = try await fetcher.file(u, expected: h)
                guard !Task.isCancelled else { return }
                // Decoded off the main thread; a 600 px picture decodes in a few milliseconds.
                let data = f.data
                let img = await Task.detached(priority: .userInitiated) { UIImage(data: data)?.preparingForDisplay() }.value
                // Detached decoding can finish after a replacement load has already
                // succeeded or failed. Only the current load may publish either result.
                guard !Task.isCancelled else { return }
                if let img {
                    withAnimation(.easeOut(duration: Motion.pictureFadeIn)) { image = img }
                    loadedURL = u
                    failure = nil
                    tileState?.wrappedValue = .loaded
                    return
                }
                MissingPictures.urls.insert(u)
                if reason != .full { reason = .response }
            } catch {
                guard !Task.isCancelled else { return }
                if case NetError.status(let status) = error, status == 404 || status == 410 {
                    MissingPictures.urls.insert(u)
                }
                reason.record(error)
            }
        }
        guard !Task.isCancelled else { return }
        if tries.isEmpty, let url, MissingPictures.urls.contains(url) { reason = .response }
        // A stand-in on screen is a picture: no failure line over it.
        if image == nil {
            if let failedText { failure = reason.message(fallback: failedText) }
            if let tileState, !tries.isEmpty || url.map({ MissingPictures.urls.contains($0) }) == true {
                tileState.wrappedValue = .failed(reason.message(fallback: Words.needsConnection))
            }
        }
    }
}
