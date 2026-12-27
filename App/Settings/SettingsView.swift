import SwiftUI
import AMCore

/// Settings: Text size on a slider with its preview, one switch that keeps the gallery's pictures, with their size, then About
/// and the privacy policy (in the reader) and Send a message (in Safari). No hair line stands in it: space parts its three sections (the owner, 26 December 2026).
struct SettingsView: View {
    enum Page: Hashable { case about, privacy, offline }
    private let returningTo: Binding<Page?>
    private let leaving: (Page) -> Void

    init(returningTo page: Binding<Page?> = .constant(nil), leaving: @escaping (Page) -> Void = { _ in }) {
        returningTo = page
        self.leaving = leaving
    }

    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    /// A finger that scrolls Settings sets nothing in it.
    @State private var drag = DragGuard()
    @State private var outsidePlays = 0

    var body: some View {
        Group {
            switch Provisional.messageRoute {
            // A sheet as tall as what it holds asks for that height, and a NavigationStack answers 0 (SettingsSizing).
            case .safari: sheet
            case .inApp: NavigationStack { sheet }
            }
        }
        .overlay(alignment: .topLeading) {
            GeometryReader { g in
                Color.clear.onChange(of: "root \(g.size) safe \(g.safeAreaInsets.top) \(g.safeAreaInsets.bottom)", initial: true) { _, s in SizeLog.shared.add(s) }
            }
        }
        .overlay(alignment: .topLeading) {
            Text(verbatim: SizeLog.shared.lines.joined(separator: " | ")).font(.system(size: 1)).lineLimit(1).frame(width: 3, height: 3).opacity(0.01).accessibilityIdentifier("size-log")
        }
        .background { if TestSwitch.old("S2") { ContainerOnly().frame(width: 0, height: 0) } }
        .ignoresSafeArea(TestSwitch.old("S1") ? .keyboard : [])
        .presentationSizing(SettingsSizing(large: typeSize.isAccessibilitySize))
        .tint(Theme.ink)
        .background { KeyCatcher(escape: { dismiss() }).frame(width: 1, height: 1).accessibilityHidden(true) }   // Escape (B-19)
        .task { model.readKept() }
    }

    private var sheet: some View {
            VStack(spacing: 0) {
            SheetHeader(close: Words.close) { dismiss() } lead: { SheetTitle(text: Words.settings, id: "settings-title") }
                .onSheetGrid().background(Theme.paper).zIndex(1)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // The page's size, not a multiple of the system's: the four sizes are the same four at every
                    // system text size, and the sample is as large as the page's text will be.
                    let scale = Double(bodySize / 17)
                    let size = ReadingSize.factor(step: model.textStep, scale: scale)
                    let selected = ReadingSize.selected(step: model.textStep, scale: scale)
                    SheetHeading(text: "Reading", first: true)
                        .accessibilityIdentifier("settings-reading")
                    SheetSlider(words: Words.textSize, stops: ReadingSize.offered.map(Self.name), chosen: ReadingSize.offered.firstIndex(of: selected) ?? 0,
                                id: "size-slider", drag: drag) { model.chooseSize(ReadingSize.offered[$0], scale: scale) }
                    SheetPreview(text: model.index?.pieces.first(where: { $0.kind == .essay })?.card?.line ?? Words.appName, scale: CGFloat(size / scale))
                    // "New essays" (alerts) is gone until 1.1: it did nothing (App Review audit, item 3).

                    onThisDevice

                    SheetHeading(text: Words.appName, over: .section)
                    NavRow(title: "About Artificial Minds", drag: drag) {   // the mock's words
                        if model.readerPath.isEmpty { model.readerReturn = .settings; leaving(.about) }
                        model.open(URL(string: "https://artificial-minds.org/about/about.html")!); dismiss()
                    }
                    .id(Page.about)
                    NavRow(title: Words.privacyPolicy, drag: drag) {
                        if model.readerPath.isEmpty { model.readerReturn = .settings; leaving(.privacy) }
                        model.open(URL(string: "https://artificial-minds.org/privacy/privacy.html")!); dismiss()
                    }
                    .id(Page.privacy)
                    // Last, since it alone leaves the app (the owner, 26 December 2026).
                    switch Provisional.messageRoute {
                    case .safari:
                        // Owner's decision (NOTES, sitting 7): the About page's form, in Safari, on every real device,
                        // whether or not the app counts visits (Pundir, 15 December 2026). The switch is BuildFlags'
                        // openMessageForm: off in test builds, where Safari's visit to the live page would be counted
                        // (Pundir, 14 December 2026), so the row opens nothing and the address goes to the trace.
                        Button {
                            drag.tap {
                            outsidePlays += 1
                            #if AM_ISOLATED_REGRESSION
                            model.trace("isolated regression: message handoff disabled")
                            #else
                            if AppBuildFlags.current.isOn(.openMessageForm) { openURL(Provisional.messageFormURL) }
                            else { model.trace("send a message: not opened, openMessageForm off: \(Provisional.messageFormURL.absoluteString)") }
                            #endif
                            }
                        } label: { NavRowLabel(title: Words.sendMessage, icon: "am-open-external", plays: outsidePlays) }
                            .buttonStyle(.plain)
                            .accessibilityHint("Opens in Safari")
                    case .inApp:
                        NavigationLink { MessageView() } label: { NavRowLabel(title: Words.sendMessage) }
                            .buttonStyle(.plain)
                    }
                    if AppModel.tracing {
                        // UI tests only: the trace's Send a message lines (the reader's trace label shows only in the reader).
                        Text(model.readerTrace.filter { $0.contains("send a message") }.suffix(3).joined(separator: "\n"))
                            .font(.system(size: 1)).opacity(0.01)
                            .accessibilityIdentifier("settings-trace")
                        // What the gallery's switch does not say.
                        Text(verbatim: "\(model.galleryKept ? "whole" : "part"), \(model.keepBreaks) breaks, \(model.storedBytes) bytes")
                            .font(.system(size: 1)).opacity(0.01)
                            .accessibilityIdentifier("keep-trace")
                    }
                    #if DEBUG
                    if let id = TestSwitch.adjust { AdjustProbe(id: id) }
                    #endif
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, SheetGrid.first).padding(.bottom, SheetGrid.foot)
                .onSheetGrid()
                .watchesDrags(drag)
            }
            .modifier(SettingsLinkReturn(target: returningTo))
            }
            .background(Theme.paper)
            .ignoresSafeArea(.keyboard)        // no field here (KeyboardRoom)
            .toolbar(.hidden, for: .navigationBar)
    }

    /// One switch: the app keeps the gallery's pictures, or it does not. How far a download has come and what went wrong with
    /// it stand nowhere (the owner, 26 December 2026: "It's just a setting, they switch it on and tell them 44 MB"). The size
    /// stands there before anything is fetched (Guideline 4.2.3).
    @ViewBuilder private var onThisDevice: some View {
        SheetHeading(text: "On this device", over: .box)
        SheetSwitch(words: Words.keepGallery, under: gallerySize, on: model.galleryWanted, id: "keep-gallery", drag: drag) { model.keepGallery($0) }
            .id(Page.offline)
        if model.storeFull {
            SecondaryText(text: Text(Words.deviceFull), marks: false)   // drafted in sitting 1; shown now (review S-04)
                .accessibilityIdentifier("device-full")
        }
    }

    private var gallerySize: String {
        model.index.flatMap { OfflinePolicy.size(of: .galleryPictures, index: $0, measured: model.measuredKeepSizes) }.map(Words.megabytes) ?? ""
    }

    private static func name(_ step: Double) -> String {
        let percent = Int((100 * step).rounded())
        return (percent <= 100 ? "Standard" : percent <= 110 ? "Medium" : percent <= 120 ? "Large" : "Extra large") + " " + String(percent) + "%"
    }
}

/// Scratch branch alone.
@Observable @MainActor final class SizeLog {
    static let shared = SizeLog()
    var lines: [String] = []
    func add(_ s: String) { if lines.contains(s) { return }; lines.append(s); if lines.count > 40 { lines.removeFirst() } }
}
private struct ContainerOnly: UIViewControllerRepresentable {
    final class Finder: UIViewController {
        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            var p = parent
            while let x = p {
                let host = x as? UIHostingController<AnyView>
                host?.safeAreaRegions = .container
                let what = "parent \(String(describing: type(of: x)).prefix(60)) \(host != nil)"
                DispatchQueue.main.async { SizeLog.shared.add(what) }
                p = x.parent
            }
        }
    }
    func makeUIViewController(context: Context) -> Finder { Finder() }
    func updateUIViewController(_ v: Finder, context: Context) {}
}

/// On an iPad Settings is as wide as the system's form sheet and as tall as what it holds, and where the screen has less room it
/// scrolls. The form sheet's own height is 640 points whatever stands in it, and 660 where the system adds the room of the home
/// indicator: both cut the last row (Duet's sixth walk). At the accessibility text sizes that width holds a few words at a time, so
/// Settings then takes a page (Duet's B32). An iPhone's sheet has one size either way.
private struct SettingsSizing: PresentationSizing {
    var large: Bool
    func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
        let page = PagePresentationSizing.page.proposedSize(for: root, context: context)
        guard !large else { return page }
        let width = FormPresentationSizing.form.proposedSize(for: root, context: context).width
        let whole = root.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        Task { @MainActor in SizeLog.shared.add("asked: whole \(whole), page \(page.height ?? -1)") }
        return ProposedViewSize(width: width, height: min(whole, page.height ?? whole))
    }
}

// The notice can sit above a tab or inside its list. Both use the current window's sheet.
private struct SettingsDestinationKey: EnvironmentKey {
    static let defaultValue: Binding<SettingsView.Page?> = .constant(nil)
}

extension EnvironmentValues {
    var settingsDestination: Binding<SettingsView.Page?> {
        get { self[SettingsDestinationKey.self] }
        set { self[SettingsDestinationKey.self] = newValue }
    }
}

/// The line that the device is full can come a moment after the rest. The first non-empty layout can be shorter than the
/// final Settings sheet.
private struct SettingsLinkReturn: ViewModifier {
    @Binding var target: SettingsView.Page?
    @State private var laidOut = false
    @State private var followPrivacy = false

    private struct Heights: Equatable {
        let content: CGFloat
        let viewport: CGFloat
        var ready: Bool { content > 0 && viewport > 0 }
    }

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .onScrollPhaseChange { _, phase in
                    if phase == .tracking || phase == .interacting { followPrivacy = false }
                }
                // Exclude the offset so scrolling to the link cannot itself trigger another jump.
                .onScrollGeometryChange(for: Heights.self, of: {
                    Heights(content: $0.contentSize.height,
                            viewport: $0.containerSize.height - $0.contentInsets.top - $0.contentInsets.bottom)
                }) { _, heights in
                    laidOut = heights.ready
                    if followPrivacy && heights.ready {
                        proxy.scrollTo(SettingsView.Page.privacy, anchor: .center)
                    }
                }
                .onChange(of: laidOut ? target : nil, initial: true) { _, page in
                    guard let page else { return }
                    followPrivacy = page == .privacy
                    proxy.scrollTo(page, anchor: page == .offline ? .top : .center)
                    target = nil
                }
        }
    }
}

/// A row that leads on: a chevron at its end, or the opens-outside icon for one that leaves the app.
struct NavRowLabel: View {
    var title: String
    var icon = "am-chevron-right"
    var plays = 0
    var body: some View {
        SheetRow(words: title, rule: false) {
            if icon == "am-open-external" { Text("Opens in Safari").sheetType(.small).accessibilityHidden(true) }
        } trailing: { SheetArrow(icon: icon, plays: plays) }
    }
}

struct NavRow: View {
    var title: String
    var drag: DragGuard
    var action: () -> Void
    @State private var plays = 0
    var body: some View {
        Button { drag.tap { plays += 1; action() } } label: { NavRowLabel(title: title, plays: plays) }.buttonStyle(SheetPress())
    }
}
