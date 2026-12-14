import SwiftUI
import UIKit
import LinkPresentation
import AMCore

/// The system's share sheet with a header that names what is shared: the piece's title and its picture
/// (LPLinkMetadata), not only the site's address and a compass (tester C-10). Presented as a sheet, so it also opens on
/// the iPad, where a ShareLink in the reader's bar showed nothing (tester B-05).
/// Not used on the Mac: there the activity controller must be a popover anchored to its button, so the reader and the
/// experiment screen use a ShareLink instead.
struct ShareSheet: UIViewControllerRepresentable {
    var url: URL
    var title: String
    var image: UIImage?
    /// Called when the sheet is done (shared or cancelled): the activity controller dismisses itself, so the owner of
    /// the sheet must forget it, or the next Share shows nothing (review R-08).
    var onDone: () -> Void = {}

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: [Item(url: url, title: title, image: image)], applicationActivities: nil)
        let done = onDone
        vc.completionWithItemsHandler = { _, _, _, _ in done() }
        return vc
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}

    final class Item: NSObject, UIActivityItemSource {
        let url: URL, title: String, image: UIImage?
        init(url: URL, title: String, image: UIImage?) { self.url = url; self.title = title; self.image = image }
        func activityViewControllerPlaceholderItem(_ c: UIActivityViewController) -> Any { url }
        func activityViewController(_ c: UIActivityViewController, itemForActivityType t: UIActivity.ActivityType?) -> Any? { url }
        func activityViewController(_ c: UIActivityViewController, subjectForActivityType t: UIActivity.ActivityType?) -> String { title }
        func activityViewControllerLinkMetadata(_ c: UIActivityViewController) -> LPLinkMetadata? {
            let m = LPLinkMetadata()
            m.originalURL = url; m.url = url; m.title = title
            if let image { let p = NSItemProvider(object: image); m.imageProvider = p; m.iconProvider = p }
            return m
        }
    }
}

/// What to share, ready for the sheet: the address, the title, and the piece's picture from the store.
struct ShareTarget: Identifiable {
    /// A new one each time, so a second Share on the same page presents again (review R-08).
    let id = UUID()
    var url: URL
    var title: String
    var image: UIImage?

    @MainActor static func make(_ model: AppModel, url: URL, title: String, picture: URL?) async -> ShareTarget {
        var img: UIImage?
        // The picture only if it comes within a second: Share never waits on a slow network (review R-20).
        if let picture, let fetcher = model.fetcher {
            img = await withTaskGroup(of: UIImage?.self) { g in
                g.addTask { (try? await fetcher.file(picture, expected: nil)).flatMap { UIImage(data: $0.data) } }
                g.addTask { try? await Task.sleep(for: .seconds(1)); return nil }
                let first = await g.next() ?? nil
                g.cancelAll()
                return first
            }
        }
        return ShareTarget(url: url, title: title, image: img)
    }
}
