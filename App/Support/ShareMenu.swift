import SwiftUI
import UIKit
import AMCore

/// The website's share choices in the website's order, each opening the address the website's own share panel opens.
/// "More options" is not one of them: it opens the system's sheet.
enum ShareChoice: String, CaseIterable {
    case copyLink, email, whatsApp, linkedIn, x, bluesky

    var title: String {
        switch self {
        case .copyLink: Words.copyLink
        case .email: Words.email
        case .whatsApp: Words.whatsApp
        case .linkedIn: Words.linkedIn
        case .x: Words.x
        case .bluesky: Words.bluesky
        }
    }

    var icon: String {
        switch self {
        case .copyLink: "am-copy-link"
        case .email: "am-email"
        case .whatsApp: "am-whatsapp"
        case .linkedIn: "am-linkedin"
        case .x: "am-x"
        case .bluesky: "am-bluesky"
        }
    }

    /// Where the choice leads; none for Copy link.
    func address(link: URL, title: String) -> URL? {
        let both = title + " " + link.absoluteString
        let base: String, items: [(String, String)]
        switch self {
        case .copyLink: return nil
        case .email: base = "mailto:"; items = [("subject", title), ("body", link.absoluteString)]
        case .whatsApp: base = "https://wa.me/"; items = [("text", both)]
        case .linkedIn: base = "https://www.linkedin.com/sharing/share-offsite/"; items = [("url", link.absoluteString)]
        case .x: base = "https://x.com/intent/tweet"; items = [("text", title), ("url", link.absoluteString)]
        case .bluesky: base = "https://bsky.app/intent/compose"; items = [("text", both)]
        }
        var c = URLComponents(string: base)
        c?.queryItems = items.map { URLQueryItem(name: $0.0, value: $0.1) }
        return c?.url
    }
}

/// A button whose tap opens the share choices as the system's own menu: Share in the reader's bar, and the control at an
/// article's end, where the web view lays a clear one over the page's words and opens it (SiteWebView.showShareMenu).
final class ShareMenuButton: UIButton {
    var target: () -> ShareTarget
    /// The menu's small title; empty for a page that is no article.
    var heading: String { didSet { if heading != oldValue { menu = choices() } } }
    /// The menu has closed.
    var onEnd: (() -> Void)?
    /// The menu of some share button is on the screen, or still leaving it.
    private(set) static var isOpen = false
    private var copied = false
    private var copies = 0

    init(heading: String, target: @escaping () -> ShareTarget) {
        self.target = target
        self.heading = heading
        super.init(frame: .zero)
        showsMenuAsPrimaryAction = true
        preferredMenuElementOrder = .fixed      // the site's order also where the menu opens upward
        menu = choices()
    }

    required init?(coder: NSCoder) { nil }

    private func choices() -> UIMenu {
        let rows = ShareChoice.allCases.map { choice in
            UIAction(title: choice == .copyLink && copied ? Words.linkCopied : choice.title,
                     image: InkIcon.uiImage(choice.icon, size: 22), identifier: .init("share-" + choice.rawValue),
                     attributes: choice == .copyLink ? .keepsMenuPresented : []) { [weak self] _ in self?.run(choice) }
        }
        let more = UIAction(title: Words.moreOptions, image: InkIcon.uiImage("am-more-options", size: 22),
                            identifier: .init("share-more")) { [weak self] _ in
            guard let self else { return }
            ShareSheet.present(self.target(), anchor: self.convert(self.bounds, to: nil))
        }
        return UIMenu(title: heading, children: [UIMenu(options: .displayInline, children: rows),
                                                 UIMenu(options: .displayInline, children: [more])])
    }

    private func run(_ choice: ShareChoice) {
        let t = target()
        guard let url = choice.address(link: t.url, title: t.title) else { return copy(t.url) }
        ShareAnchor.report?("share opens \(url.absoluteString)")
        #if !AM_ISOLATED_REGRESSION
        if !TestSwitch.offline { UIApplication.shared.open(url) }
        #endif
    }

    /// The menu stays, and its row says for two seconds that the link is copied.
    private func copy(_ link: URL) {
        #if !AM_ISOLATED_REGRESSION
        UIPasteboard.general.url = link
        #endif
        copies += 1
        let mine = copies
        say(copied: true)
        UIAccessibility.post(notification: .announcement, argument: Words.linkCopied)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            if let self, self.copies == mine { self.say(copied: false) }
        }
    }

    /// A new menu on the button changes the one on the screen too.
    private func say(copied now: Bool) {
        guard copied != now else { return }
        copied = now
        menu = choices()
    }

    override func contextMenuInteraction(_ interaction: UIContextMenuInteraction, willDisplayMenuFor configuration: UIContextMenuConfiguration,
                                         animator: (any UIContextMenuInteractionAnimating)?) {
        super.contextMenuInteraction(interaction, willDisplayMenuFor: configuration, animator: animator)
        Self.isOpen = true
    }

    /// A page that goes while its menu is up (a link from outside) leaves no menu behind.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { Self.isOpen = false }
    }

    override func contextMenuInteraction(_ interaction: UIContextMenuInteraction, willEndFor configuration: UIContextMenuConfiguration,
                                         animator: (any UIContextMenuInteractionAnimating)?) {
        super.contextMenuInteraction(interaction, willEndFor: configuration, animator: animator)
        let end = { [weak self] in
            Self.isOpen = false
            guard let self else { return }
            self.say(copied: false)
            self.onEnd?()
        }
        if let animator { animator.addCompletion(end) } else { end() }
    }
}

/// Share in the bar of an article or an experiment.
struct ShareMenuIcon: UIViewRepresentable {
    var heading: String
    var target: () -> ShareTarget

    func makeUIView(context: Context) -> ShareMenuButton {
        let b = ShareMenuButton(heading: heading, target: target)
        b.setImage(InkIcon.uiImage("am-share", size: 20), for: .normal)
        b.tintColor = UIColor(Theme.ink)
        b.accessibilityLabel = Words.share
        return b
    }

    func updateUIView(_ b: ShareMenuButton, context: Context) {
        b.target = target
        b.heading = heading
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: ShareMenuButton, context: Context) -> CGSize? { CGSize(width: 44, height: 44) }
}
