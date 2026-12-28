import SwiftUI
import UIKit
import UniformTypeIdentifiers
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

    /// Where the choice leads; none for Copy link. `line`: what the website writes over the address in an email.
    func address(link: URL, title: String, line: String) -> URL? {
        let both = title + " " + link.absoluteString
        let base: String, items: [(String, String)]
        switch self {
        case .copyLink: return nil
        case .email:
            base = "mailto:"
            items = [("subject", title), ("body", (line.isEmpty ? "" : line + "\r\n") + link.absoluteString)]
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

/// A page as the share panel shows it: the panel's title, and on the card the drawing, an article's number and the page's name.
struct SharedPage {
    var heading: String
    var number = ""
    var title: String
    var drawing: URL?
    var fallback: URL?
    /// Over the address in an email.
    var line = ""
    var target: ShareTarget

    @MainActor init(_ model: AppModel, piece: Piece?, url: URL) {
        let menu = { (name: String) in URL(string: "https://artificial-minds.org/img/menu/\(name).webp") }
        heading = piece?.kind == .essay || piece?.kind == .gallery ? Words.shareArticle : Words.sharePage
        title = Self.title(of: piece) ?? model.coverPlan.title(for: url) ?? Words.appName
        if let piece {
            drawing = SiteCard.drawing(for: piece)
            number = model.index.map { SiteOutline.number(of: piece, in: $0) } ?? ""
            fallback = piece.card?.url
            if piece.kind != .experiment { line = piece.card?.line ?? "" }
        } else {
            switch url.path {
            case "", "/", "/index.html":
                title = Words.appName
                drawing = menu("pbrain")
                line = (model.index?.home ?? .fallback).intro.joined(separator: "\r\n\r\n")
            case "/about/about.html": title = "About Artificial Minds"; drawing = menu("pabout")
            case "/privacy/privacy.html": title = "Artificial Minds Privacy Policy"; drawing = menu("pprivacy")
            default: break
            }
        }
        target = ShareTarget.make(model, url: url, title: title, picture: piece?.listPicture?.url)
    }

    /// The name on the website's share card. It is the piece's own, but for one: the site writes article 12's with a stop.
    static func title(of piece: Piece?) -> String? {
        piece?.url.path == "/lora-fine-tuning/same-camera-new-lens.html" ? "Same Camera, New Lens. LoRA Fine-Tuning" : piece?.title
    }
}

/// The website's share panel. Every share button of the reader, of an experiment and of the tabs opens it. Up to 760
/// points wide it is a sheet at the bottom edge over a faint veil; wider, a card under the button that asked, or beside
/// "Share this article" at a page's end, as the website places it (its menu-script.js, `place`).
@MainActor
enum SharePanel {
    private static weak var shown: Host?
    static var isOpen: Bool { shown != nil }

    /// `anchor`: the button, in the window's points. `onEnd`: the panel has gone.
    static func present(_ page: SharedPage, model: AppModel, anchor: CGRect, atEnd: Bool = false, tries: Int = 0, onEnd: (() -> Void)? = nil) {
        guard shown == nil else { return }
        Opening.shared.way()
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first,
              let window = scene.keyWindow ?? scene.windows.first, var top = window.rootViewController else { onEnd?(); return }
        while let p = top.presentedViewController { top = p }
        if top.isBeingPresented || top.isBeingDismissed {
            guard tries < 20 else { onEnd?(); return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                present(page, model: model, anchor: anchor, atEnd: atEnd, tries: tries + 1, onEnd: onEnd)
            }
            return
        }
        let state = SharePanelState()
        let host = Host(rootView: AnyView(SharePanelView(page: page, anchor: anchor, atEnd: atEnd, state: state,
                                                         close: { close() }).environment(model)))
        host.state = state
        host.onEnd = onEnd
        host.modalPresentationStyle = .overFullScreen
        host.view.backgroundColor = .clear
        host.safeAreaRegions = .container      // no field here (KeyboardRoom)
        shown = host
        top.present(host, animated: false)
    }

    /// `now`: the page under it is leaving, so the panel goes with it, with no motion.
    static func close(now: Bool = false) {
        guard let host = shown, let state = host.state, !state.closing else { return }
        state.closing = true
        let leave = {
            shown = nil
            let end = host.onEnd
            host.onEnd = nil
            if host.presentingViewController != nil { host.dismiss(animated: false) { end?() } } else { end?() }
        }
        if now || UIAccessibility.isReduceMotionEnabled { return leave() }
        withAnimation(.easeOut(duration: 0.2)) { state.up = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { leave() }
    }

    final class Host: UIHostingController<AnyView> {
        var state: SharePanelState?
        var onEnd: (() -> Void)?

        /// Taken away by something else, such as a link from outside.
        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            guard presentingViewController == nil else { return }
            onEnd?()
            onEnd = nil
        }
    }
}

@Observable @MainActor final class SharePanelState {
    var up = false
    var closing = false
    var copied = false
    var copies = 0
}

private struct SharePanelView: View {
    var page: SharedPage
    var anchor: CGRect
    var atEnd: Bool
    var state: SharePanelState
    var close: () -> Void
    @State private var height: CGFloat = 0
    @State private var pull: CGFloat = 0

    var body: some View {
        GeometryReader { g in
            let safe = g.safeAreaInsets
            let w = g.size.width + safe.leading + safe.trailing, h = g.size.height + safe.top + safe.bottom
            let sheet = w <= 760
            let box = sheet ? CGRect(x: 0, y: h - min(height, h * 0.88), width: w, height: min(height, h * 0.88))
                : place(width: w, height: h, safe: safe)
            ZStack(alignment: .topLeading) {
                // A tap outside closes the panel and reaches nothing under it.
                Theme.ink.opacity(sheet && state.up ? 0.04 : 0)
                    .contentShape(Rectangle())
                    .onTapGesture { close() }
                    .accessibilityHidden(true)
                panel(sheet: sheet, safe: safe, fits: height <= box.height + 0.5)
                    .frame(width: box.width, height: height == 0 ? nil : box.height, alignment: .top)
                    .offset(x: box.minX, y: box.minY + (sheet ? (state.up ? pull : box.height + 8) : 0))
                    .opacity(height > 0 && (sheet || state.up) ? 1 : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .ignoresSafeArea()
        }
        .closesOnEscape(close)
        .accessibilityAction(.escape) { close() }
    }

    private func panel(sheet: Bool, safe: EdgeInsets, fits: Bool) -> some View {
        let corner = SheetGrid.corner
        let shape = UnevenRoundedRectangle(topLeadingRadius: corner, bottomLeadingRadius: sheet ? 0 : corner,
                                           bottomTrailingRadius: sheet ? 0 : corner, topTrailingRadius: corner)
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SheetHeader(close: Words.close, closeID: "share-close", action: close) { SheetTitle(text: page.heading, id: "share-heading") }
                ArticleCard(number: page.number, title: page.title, drawing: page.drawing, fallback: page.fallback)
                    .accessibilityIdentifier("share-card")
                    .padding(.vertical, SheetGrid.first)
                ForEach(ShareChoice.allCases, id: \.rawValue) { choice in
                    ShareRow(title: choice.title, mark: choice == .copyLink ? .copyLink(copies: state.copies) : .icon(choice.icon), rule: choice != .copyLink,
                             status: choice == .copyLink && state.copied ? Words.linkCopied : nil) { _ in run(choice) }
                        .accessibilityIdentifier("share-" + choice.rawValue)
                }
                ShareRow(title: Words.moreOptions, mark: .icon("am-more-options"), rule: true) { row in
                    ShareSheet.present(page.target, anchor: row)
                }
                .accessibilityIdentifier("share-more")
            }
            .onSheetGrid()
            .padding(.leading, sheet ? safe.leading : 0).padding(.trailing, sheet ? safe.trailing : 0)
            .padding(.bottom, sheet ? SheetGrid.first + safe.bottom : SheetGrid.margin)      // clear of the card's round corners
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { new in
                height = new
                guard !state.up, !state.closing else { return }
                withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : .easeOut(duration: 0.2)) { state.up = true }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDisabled(fits)
        .background(Theme.paper)
        .clipShape(shape)
        .sheetEdge(!sheet)
        .shadow(color: Theme.ink.opacity(0.08), radius: 12, y: 8)
        // A pull down closes the sheet, as it does every sheet of the phone.
        .highPriorityGesture(DragGesture(minimumDistance: 14)
            .onChanged { pull = max(0, $0.translation.height) }
            .onEnded { d in
                if d.translation.height > 90 || d.predictedEndTranslation.height > 220 { close() }
                else { withAnimation(.easeOut(duration: 0.2)) { pull = 0 } }
            }, isEnabled: sheet && fits)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("share-panel")
        .accessibilityAddTraits(.isModal)
    }

    /// The card on a wide screen, by the website's own rule.
    private func place(width w: CGFloat, height h: CGFloat, safe: EdgeInsets) -> CGRect {
        let wide = min(456, w - 32), edge: CGFloat = 16
        guard atEnd else {
            let top = max(anchor.maxY, safe.top + 40) + 10
            return CGRect(x: w - max(edge, safe.trailing + 8) - wide, y: top, width: wide, height: min(height, h - top - edge - safe.bottom))
        }
        let head = safe.top + 58, foot = h - edge
        let below = anchor.minY - head < height && foot - anchor.maxY >= height
        let above = anchor.minY - head >= height
        let beside = !below && !above && anchor.minX - 12 - wide >= edge
        let right = max(edge, w - (beside ? anchor.minX - 12 : anchor.maxX))
        let tall = min(height, below ? foot - anchor.maxY : foot - head)
        let top = below ? anchor.maxY : (above ? anchor.minY : foot) - tall
        return CGRect(x: w - right - wide, y: top, width: wide, height: tall)
    }

    private func run(_ choice: ShareChoice) {
        let link = page.target.url
        guard let url = choice.address(link: link, title: page.title, line: page.line) else { return copy(link) }
        ShareAnchor.report?("share opens \(url.absoluteString)")
        #if !AM_ISOLATED_REGRESSION
        if !TestSwitch.offline { UIApplication.shared.open(url) }
        #endif
    }

    /// The panel stays, and says at the row's right end for four seconds that the link is copied. The row's icon moves (CopyLinkInk).
    private func copy(_ link: URL) {
        #if !AM_ISOLATED_REGRESSION
        UIPasteboard.general.setItems([[UTType.url.identifier: link, UTType.utf8PlainText.identifier: link.absoluteString]])
        #endif
        state.copies += 1
        let mine = state.copies
        state.copied = true
        UIAccessibility.post(notification: .announcement, argument: Words.linkCopied)
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [state] in
            if state.copies == mine { state.copied = false }
        }
    }
}

/// One choice: its icon and its name. What happened to it is said beside the button, at the row's right end, and at the
/// accessibility sizes under the button's words, which have the width to themselves.
private struct ShareRow: View {
    var title: String
    var mark: SheetMark
    var rule: Bool
    var status: String?
    var action: (CGRect) -> Void
    @State private var frame = CGRect.zero
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let large = size.isAccessibilitySize
        let layout = large ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: SheetGrid.gap))
        layout {
            Button { action(frame) } label: { SheetRow(mark: mark, words: title, rule: rule) }
                .buttonStyle(SheetPress())
            if let status {
                SheetLabel(text: status).accessibilityIdentifier("share-status")
                    .padding(.leading, large ? SheetGrid.mark + SheetGrid.gap : 0).padding(.bottom, large ? SheetGrid.gap : 0)
            }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0 }
    }
}

/// Share in a bar. While its panel is open it is red and its arrow stands 2 points higher, as the website's.
final class ShareButton: UIButton {
    var page: (() -> SharedPage)?
    weak var model: AppModel?
    private var mine = false
    private static let size: CGFloat = 20
    /// How far the arrow is up, from 0 to 1.
    private var raised = 0.0
    private let clock = InkClock()

    init() {
        super.init(frame: .zero)
        setImage(InkIcon.uiImage("am-share", size: Self.size), for: .normal)
        tintColor = UIColor(Theme.ink)
        tintAdjustmentMode = .normal
        accessibilityLabel = Words.share
        addAction(UIAction { [weak self] _ in self?.open() }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    private func open() {
        guard let page, let model, !SharePanel.isOpen else { return }
        mine = true
        tintColor = UIColor(Theme.red)
        SharePanel.present(page(), model: model, anchor: convert(bounds, to: nil)) { [weak self] in
            self?.mine = false
            self?.arrow(up: false)
            self?.tintColor = UIColor(Theme.ink)
        }
        arrow(up: true)
    }

    /// The arrow alone moves, in a fifth of a second, and the tray stays. With Reduce Motion it stays where it is.
    private func arrow(up: Bool) {
        guard up ? !InkPlay.still : raised > 0 else { return }
        if up { InkPlay.note("am-share", 200) }
        let from = raised, to = up ? 1.0 : 0
        clock.run(0.2) { [weak self] t in
            guard let self else { return }
            raised = from + (to - from) * Ease.out(t)
            setImage(raised == 0 ? InkIcon.uiImage("am-share", size: Self.size)
                     : InkPlay.draw(InkMotion.share(raised: raised * 2 * 128 / Self.size), of: "am-share", size: Self.size), for: .normal)
        }
    }

    /// A page that goes while its panel is up (a link from outside) leaves no panel behind.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil, mine { SharePanel.close(now: true) }
    }
}

struct ShareIcon: UIViewRepresentable {
    @Environment(AppModel.self) private var model
    var piece: Piece?
    var url: URL

    func makeUIView(context: Context) -> ShareButton { ShareButton() }

    func updateUIView(_ b: ShareButton, context: Context) {
        let model = model, piece = piece, url = url
        b.model = model
        b.page = { SharedPage(model, piece: piece, url: url) }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: ShareButton, context: Context) -> CGSize? { CGSize(width: 44, height: 44) }
}
