import SwiftUI
import UIKit
import LinkPresentation
import AMCore

/// The system's share sheet with a header that names what is shared: the piece's title and its picture
/// (LPLinkMetadata), not only the site's address and a compass (tester C-10). Presented as a sheet, so it also opens on
/// the iPad, where a ShareLink in the reader's bar showed nothing (tester B-05).
struct ShareSheet: UIViewControllerRepresentable {
    var url: URL
    var title: String
    var image: UIImage?

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [Item(url: url, title: title, image: image)], applicationActivities: nil)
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
    var id: String { url.absoluteString }
    var url: URL
    var title: String
    var image: UIImage?

    @MainActor static func make(_ model: AppModel, url: URL, title: String, picture: URL?) async -> ShareTarget {
        var img: UIImage?
        if let picture, let fetcher = model.fetcher, let f = try? await fetcher.file(picture, expected: nil) { img = UIImage(data: f.data) }
        return ShareTarget(url: url, title: title, image: img)
    }
}
