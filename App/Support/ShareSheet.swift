import SwiftUI
import UIKit
import LinkPresentation
import ImageIO
import AMCore

/// The system's share sheet with a header that names what is shared: the piece's title and its picture
/// (LPLinkMetadata), not only the site's address and a compass (tester C-10). Presented as a sheet, so it also opens on
/// the iPad, where a ShareLink in the reader's bar showed nothing (tester B-05).
struct ShareSheet: UIViewControllerRepresentable {
    var url: URL
    var title: String
    /// The piece's picture for the header, fetched while the sheet is already up: the sheet never waits for it
    /// (blind C retest R2-C-07: a dimmed screen for 10 s before the sheet came).
    var loadImage: (@Sendable () async -> UIImage?)?
    /// Called when the sheet is done (shared or cancelled): the activity controller dismisses itself, so the owner of
    /// the sheet must forget it, or the next Share shows nothing (review R-08).
    var onDone: () -> Void = {}

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: [Item(url: url, title: title, loadImage: loadImage)], applicationActivities: nil)
        let done = onDone
        vc.completionWithItemsHandler = { _, _, _, _ in done() }
        return vc
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}

    final class Item: NSObject, UIActivityItemSource {
        let url: URL, title: String
        let loadImage: (@Sendable () async -> UIImage?)?
        init(url: URL, title: String, loadImage: (@Sendable () async -> UIImage?)?) {
            self.url = url; self.title = title; self.loadImage = loadImage
        }
        func activityViewControllerPlaceholderItem(_ c: UIActivityViewController) -> Any { url }
        func activityViewController(_ c: UIActivityViewController, itemForActivityType t: UIActivity.ActivityType?) -> Any? { url }
        func activityViewController(_ c: UIActivityViewController, subjectForActivityType t: UIActivity.ActivityType?) -> String { title }
        func activityViewControllerLinkMetadata(_ c: UIActivityViewController) -> LPLinkMetadata? {
            let m = LPLinkMetadata()
            m.originalURL = url; m.url = url; m.title = title
            if let loadImage {
                // Loaded when the sheet asks for it, not before the sheet is shown.
                let p = NSItemProvider()
                p.registerObject(ofClass: UIImage.self, visibility: .all) { done in
                    Task { done(await loadImage(), nil) }
                    return nil
                }
                m.imageProvider = p
                m.iconProvider = p
            }
            return m
        }
    }
}

extension ShareSheet {
    /// The system's share sheet presented by UIKit itself from the top screen: on an iPad a popover at the Share button
    /// (`anchor`, in the window's points), on a phone the system's own sheet, shown as soon as the system has it, never
    /// an empty dimmed sheet of ours first (tester B retest B-05, R2-B-05; C retest R2-C-07: 3 to 10 s of a dimmed
    /// screen with nothing on it).
    @MainActor static func present(_ t: ShareTarget, anchor: CGRect) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first,
              let window = scene.keyWindow ?? scene.windows.first, var top = window.rootViewController else { return }
        while let p = top.presentedViewController, !p.isBeingDismissed { top = p }
        let vc = UIActivityViewController(activityItems: [Item(url: t.url, title: t.title, loadImage: t.loadImage)],
                                          applicationActivities: nil)
        if let pop = vc.popoverPresentationController {
            pop.sourceView = window
            pop.sourceRect = anchor.width > 0 ? anchor : CGRect(x: window.bounds.maxX - 60, y: window.safeAreaInsets.top + 22, width: 1, height: 1)
            pop.permittedArrowDirections = [.up, .down]
        }
        top.present(vc, animated: true)
    }
}

/// What to share: the address, the title, and a way to fetch the piece's picture from the store, small.
struct ShareTarget: Identifiable {
    /// A new one each time, so a second Share on the same page presents again (review R-08).
    let id = UUID()
    var url: URL
    var title: String
    var loadImage: (@Sendable () async -> UIImage?)?

    @MainActor static func make(_ model: AppModel, url: URL, title: String, picture: URL?) -> ShareTarget {
        var load: (@Sendable () async -> UIImage?)?
        if let picture, let fetcher = model.fetcher {
            load = {
                // The picture only if it comes within a second (review R-20), cut to a thumbnail as it is read.
                await withTaskGroup(of: UIImage?.self) { g in
                    g.addTask { (try? await fetcher.file(picture, expected: nil)).flatMap { ShareTarget.thumbnail($0.data) } }
                    g.addTask { try? await Task.sleep(for: .seconds(1)); return nil }
                    let first = await g.next() ?? nil
                    g.cancelAll()
                    return first
                }
            }
        }
        return ShareTarget(url: url, title: title, loadImage: load)
    }

    static func thumbnail(_ data: Data) -> UIImage? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                     kCGImageSourceThumbnailMaxPixelSize: 600,
                                     kCGImageSourceCreateThumbnailWithTransform: true]
        return CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary).map { UIImage(cgImage: $0) }
    }
}
