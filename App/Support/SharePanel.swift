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

/// A page as the website's share panel shows it: the panel's title, and on the card the drawing and the page's name.
struct SharedPage {
    var heading: String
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

/// The card at the top of the website's share panel, and of Contents: a rounded border, the drawing on the pink tile,
/// the name in italics and the site's address in grey. The website's `.sp-what`, in its own measures: `rem` is the
/// website's letter size there, 17 points on a phone and 19 on a wide screen.
struct SharedPageCard: View {
    @Environment(\.dynamicTypeSize) private var size
    var title: String
    var drawing: URL?
    var fallback: URL?
    var rem: CGFloat = 17
    @State private var width: CGFloat = 341

    var body: some View {
        // At the accessibility sizes the words have the card's width, under the drawing.
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0.5 * rem))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 0.9 * rem))
        // In the iPad's Contents column the tile gives the words a little of its room.
        let tile = min(6.4 * rem, width * 0.36), k = tile / (6.4 * rem)
        layout {
            if drawing != nil {
                StoredImage(url: drawing, tint: .clear, contentMode: .fit, alt: "", fallback: fallback)
                    .frame(width: 5.4 * rem * k, height: 4.4 * rem * k)
                    .frame(width: tile, height: 5.2 * rem * k)
                    .background(RoundedRectangle(cornerRadius: SiteCard.tileCorner).fill(SiteCard.tile))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 0.25 * rem) {
                Text(verbatim: title)
                    .font(Theme.serif(0.92 * rem).italic()).foregroundStyle(Theme.ink)
                Text(verbatim: ContentIndex.siteHost)
                    .font(Theme.serif(0.82 * rem)).foregroundStyle(Theme.grey)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(0.4 * rem + 1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .siteCard()
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title)).accessibilityValue(Text(verbatim: ContentIndex.siteHost))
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
    @ObservationIgnored var copies = 0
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
            let rem: CGFloat = sheet ? 17 : 19
            let box = sheet ? CGRect(x: 0, y: h - min(height, h * 0.88), width: w, height: min(height, h * 0.88))
                : place(width: w, height: h, safe: safe, rem: rem)
            ZStack(alignment: .topLeading) {
                // A tap outside closes the panel and reaches nothing under it.
                Theme.ink.opacity(sheet && state.up ? 0.04 : 0)
                    .contentShape(Rectangle())
                    .onTapGesture { close() }
                    .accessibilityHidden(true)
                panel(rem: rem, sheet: sheet, safe: safe, fits: height <= box.height + 0.5)
                    .frame(width: box.width, height: height == 0 ? nil : box.height, alignment: .top)
                    .offset(x: box.minX, y: box.minY + (sheet ? (state.up ? pull : box.height + 8) : 0))
                    .opacity(height > 0 && (sheet || state.up) ? 1 : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .ignoresSafeArea()
        }
        .accessibilityAction(.escape) { close() }
    }

    private func panel(rem: CGFloat, sheet: Bool, safe: EdgeInsets, fits: Bool) -> some View {
        let side = (sheet ? 1 : 1.25) * rem
        let shape = UnevenRoundedRectangle(topLeadingRadius: 13, bottomLeadingRadius: sheet ? 0 : 13,
                                           bottomTrailingRadius: sheet ? 0 : 13, topTrailingRadius: 13)
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: rem) {
                    Text(page.heading).font(Theme.serif(1.15 * rem)).foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("share-heading")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button(action: close) {
                        Text(Words.close).font(Theme.serif(rem).lowercaseSmallCaps()).tracking(0.06 * rem)
                            .foregroundStyle(Theme.grey)
                            .padding(.horizontal, 0.5 * rem)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("share-close")
                    .padding(.trailing, -0.5 * rem)
                }
                .frame(minHeight: 3.4 * rem)
                SharedPageCard(title: page.title, drawing: page.drawing, fallback: page.fallback, rem: rem)
                    .accessibilityIdentifier("share-card")
                    .padding(.top, 0.2 * rem).padding(.bottom, 0.9 * rem)
                ForEach(ShareChoice.allCases, id: \.rawValue) { choice in
                    ShareRow(title: choice.title, icon: choice.icon, rem: rem, rule: choice != .copyLink,
                             status: choice == .copyLink && state.copied ? Words.linkCopied : nil) { _ in run(choice) }
                        .accessibilityIdentifier("share-" + choice.rawValue)
                }
                ShareRow(title: Words.moreOptions, icon: "am-more-options", rem: rem, rule: true) { row in
                    ShareSheet.present(page.target, anchor: row)
                }
                .accessibilityIdentifier("share-more")
            }
            .padding(.leading, side + (sheet ? safe.leading : 0)).padding(.trailing, side + (sheet ? safe.trailing : 0))
            .padding(.bottom, 0.55 * rem + (sheet ? safe.bottom : 0))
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
        // The sheet has a line along its top alone: its sides and foot lie on the screen's edges.
        .overlay { shape.stroke(Theme.hair, lineWidth: 1).padding(.horizontal, sheet ? -1 : 0).padding(.bottom, sheet ? -1 : 0).allowsHitTesting(false) }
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
    private func place(width w: CGFloat, height h: CGFloat, safe: EdgeInsets, rem: CGFloat) -> CGRect {
        let wide = min(24 * rem, w - 32), edge: CGFloat = 16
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

    /// The panel stays, and says at the row's right end for four seconds that the link is copied.
    private func copy(_ link: URL) {
        #if !AM_ISOLATED_REGRESSION
        // A shorter address reads better in a message: the site's pages without their ".html".
        let short = URL(string: link.absoluteString.replacingOccurrences(of: ".html", with: "")) ?? link
        UIPasteboard.general.setItems([[UTType.url.identifier: short, UTType.utf8PlainText.identifier: short.absoluteString]])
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

/// One row: the website's icon, its name, and a hair rule over it. The Menu's rows are the same (ReadingMenu).
struct ShareRow: View {
    var title: String
    var icon: String
    var rem: CGFloat
    var rule: Bool
    /// The Menu's rows: a rule under the last, the page's full letter size, the words a hair lower, an arrow that is turned.
    var foot = false
    var size: CGFloat = 0.92
    var drop: CGFloat = 0
    var turned: Double = 0
    /// Goes up with a tap, for an icon that moves.
    var plays = 0
    var status: String?
    var action: (CGRect) -> Void
    @State private var frame = CGRect.zero

    var body: some View {
        VStack(spacing: 0) {
            if rule { Rectangle().fill(Theme.hair).frame(height: 1) }
            HStack(spacing: 0) {
                Button { action(frame) } label: {
                    HStack(spacing: 0.8 * rem) {
                        MovingInk(icon, size: 24, plays: plays).rotationEffect(.degrees(turned)).frame(width: 28, height: 28).accessibilityHidden(true)
                        Text(title).font(Theme.serif(size * rem)).multilineTextAlignment(.leading).offset(y: drop * rem)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .foregroundStyle(Theme.ink)
                    .frame(minHeight: 48).contentShape(Rectangle())
                }
                .buttonStyle(ShareRowPress())
                if let status {
                    Text(status).font(Theme.serif(0.82 * rem)).foregroundStyle(Theme.inkSoft)
                        .accessibilityIdentifier("share-status")
                }
            }
            if foot { Rectangle().fill(Theme.hair).frame(height: 1) }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0 }
    }
}

private struct ShareRowPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.55 : 1)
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
