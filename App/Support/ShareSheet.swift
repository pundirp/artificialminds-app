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

    #if AM_ISOLATED_REGRESSION
    func makeUIViewController(context: Context) -> UIViewController { UIViewController() }
    func updateUIViewController(_ vc: UIViewController, context: Context) {}
    #else
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: [Item(url: url, title: title, loadImage: loadImage)], applicationActivities: nil)
        let done = onDone
        vc.completionWithItemsHandler = { _, _, _, _ in done() }
        return vc
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
    #endif

    final class Item: NSObject, UIActivityItemSource {
        let url: URL, title: String
        /// The header's words when they are not the title alone (a picture: its title, then where it hangs).
        let heading: String?
        let loadImage: (@Sendable () async -> UIImage?)?
        init(url: URL, title: String, heading: String? = nil, loadImage: (@Sendable () async -> UIImage?)?) {
            self.url = url; self.title = title; self.heading = heading; self.loadImage = loadImage
        }
        func activityViewControllerPlaceholderItem(_ c: UIActivityViewController) -> Any { url }
        func activityViewController(_ c: UIActivityViewController, itemForActivityType t: UIActivity.ActivityType?) -> Any? { url }
        func activityViewController(_ c: UIActivityViewController, subjectForActivityType t: UIActivity.ActivityType?) -> String { title }
        func activityViewControllerLinkMetadata(_ c: UIActivityViewController) -> LPLinkMetadata? {
            let m = LPLinkMetadata()
            m.originalURL = url; m.url = url; m.title = heading ?? title
            let parts = (heading ?? title).components(separatedBy: "\n"), way = UserDefaults.standard.string(forKey: "lookWay")
            if way == "nourl" { m.originalURL = nil; m.url = nil }
            if way == "path", parts.count > 1 { m.title = parts[0]; m.url = nil; m.originalURL = URL(fileURLWithPath: parts[1]) }
            if way == "both", parts.count > 1 { m.title = parts[0]; m.originalURL = URL(fileURLWithPath: parts[1]) }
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
    /// Asked for from a menu that is still closing, it waits for it, up to two seconds.
    @MainActor static func present(_ t: ShareTarget, anchor: CGRect, tries: Int = 0) {
        // UI tests: the app's own part, from the press to the hand-over to UIKit, and the whole, to UIKit's "presented"
        // (step 4, F4 and F5), on the same clock as the viewer's Share.
        #if AM_ISOLATED_REGRESSION
        return
        #else
        if tries == 0 { ShareAnchor.report?("share asked at \(ShareAnchor.clock()) ms") }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first,
              let window = scene.keyWindow ?? scene.windows.first, var top = window.rootViewController else { return }
        while let p = top.presentedViewController { top = p }
        if top is UIActivityViewController && !top.isBeingDismissed { return }
        if top.isBeingPresented || top.isBeingDismissed {
            if tries < 20 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { present(t, anchor: anchor, tries: tries + 1) }
            }
            return
        }
        let vc = UIActivityViewController(activityItems: [Item(url: t.url, title: t.title, loadImage: t.loadImage)],
                                          applicationActivities: nil)
        if let pop = vc.popoverPresentationController {
            pop.sourceView = window
            pop.sourceRect = anchor.width > 0 ? anchor : CGRect(x: window.bounds.maxX - 60, y: window.safeAreaInsets.top + 22, width: 1, height: 1)
            pop.permittedArrowDirections = [.up, .down]
        }
        ShareAnchor.report?("share presenting at \(ShareAnchor.clock()) ms")
        top.present(vc, animated: true) { ShareAnchor.report?("share presented at \(ShareAnchor.clock()) ms") }
        #endif
    }
}

/// What to share: the address, the title, and a way to fetch the piece's picture from the store, small.
struct ShareTarget: Identifiable {
    /// A new one each time, so a second Share on the same page presents again (review R-08).
    let id = UUID()
    var url: URL
    var title: String
    var loadImage: (@Sendable () async -> UIImage?)?
    /// The header's words, if not the title alone.
    var heading: String? = nil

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
        return CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary).map { whole(UIImage(cgImage: $0)) }
    }

    /// The whole picture on a white square. The share sheet fills a square with what it is given, so a tall drawing (the
    /// mirror) or a wide one lost its ends (blind list B27).
    private static func whole(_ image: UIImage) -> UIImage {
        let side = max(image.size.width, image.size.height)
        guard side > 0, image.size.width != image.size.height else { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { c in
            UIColor.white.setFill()
            c.fill(CGRect(x: 0, y: 0, width: side, height: side))
            image.draw(at: CGPoint(x: (side - image.size.width) / 2, y: (side - image.size.height) / 2))
        }
    }
}

/// The share sheet presented by UIKit itself, from a small anchor view placed on the button that asked for it: on an
/// iPad a popover pointing at that button, on an iPhone the system's sheet. Used by the picture viewer, whose Share sits
/// in the More menu: a ShareLink there presented while the menu was still going away and, on the iPad mini, nothing
/// came at all (blind B retest R2-B-02: nothing 3 s after Share).
struct ShareAnchor: UIViewRepresentable {
    /// Set to present; cleared when the sheet is done.
    @Binding var target: ShareTarget?

    /// UI tests: when the sheet has come, in the app's trace (set by AppModel), so a test times the app's own part
    /// from the press to the sheet, not XCUITest's tap and its waits around it.
    @MainActor static var report: ((String) -> Void)?
    /// Milliseconds on the wall clock, for the trace's "share asked" and "share presented" lines; the tests use only the
    /// differences. ProcessInfo's systemUptime is a required-reason API (System boot time) that the privacy manifest does
    /// not declare, so the clock reads Date (rejection audit R01; tools/check-privacy.py guards it).
    static func clock() -> Int { Int((Date().timeIntervalSince1970 * 1000).rounded()) }

    func makeUIView(context: Context) -> AnchorView {
        let v = AnchorView()
        v.isUserInteractionEnabled = false
        v.isAccessibilityElement = false
        v.backgroundColor = .clear
        return v
    }

    func updateUIView(_ v: AnchorView, context: Context) {
        v.onDone = { target = nil }
        if let t = target, v.shown != t.id {
            v.shown = t.id
            v.present(t, tries: 0)
        }
    }

    final class AnchorView: UIView {
        var shown: UUID?
        var onDone: () -> Void = {}

        /// Presents from the controller at the top of this window once nothing is being presented or dismissed there
        /// (the menu that asked may still be closing); gives up after about 2 s rather than present twice.
        func present(_ t: ShareTarget, tries: Int) {
            #if AM_ISOLATED_REGRESSION
            DispatchQueue.main.async { [weak self] in self?.onDone() }
            #else
            guard let window else { onDone(); return }
            var top = window.rootViewController
            while let p = top?.presentedViewController { top = p }
            guard let top else { onDone(); return }
            if top.isBeingPresented || top.isBeingDismissed || top is UIActivityViewController {
                if tries < 20 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.present(t, tries: tries + 1) }
                } else { onDone() }
                return
            }
            ShareAnchor.report?("share presenting at \(ShareAnchor.clock()) ms, after \(tries) waits for the menu")
            let vc = UIActivityViewController(activityItems: [ShareSheet.Item(url: t.url, title: t.title, heading: t.heading, loadImage: t.loadImage)],
                                              applicationActivities: nil)
            let done = onDone
            vc.completionWithItemsHandler = { _, _, _, _ in done() }
            if let pop = vc.popoverPresentationController {
                pop.sourceView = self
                pop.sourceRect = bounds
                pop.permittedArrowDirections = [.down, .up]
            }
            top.present(vc, animated: true) { ShareAnchor.report?("share presented at \(ShareAnchor.clock()) ms") }
            #endif
        }
    }
}
