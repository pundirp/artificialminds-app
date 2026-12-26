import SwiftUI
import AMCore

/// Settings, as the mock draws it (round 9): Text size with a preview, Keep for offline with the
/// sizes shown before anything starts (Guideline 4.2.3) and what the app keeps by itself, then About, Send a message
/// (the app's own form) and the privacy policy (in the reader).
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
        @Bindable var model = model
        NavigationStack {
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
                    SheetRow(words: Words.textSize, rule: false)
                    PageSample(text: model.index?.pieces.first(where: { $0.kind == .essay })?.card?.line ?? Words.appName, scale: CGFloat(size / scale))
                        .accessibilityIdentifier("size-sample")
                        .padding(.bottom, SheetGrid.gap)
                    // A plain stack: in a lazy grid the sizes under the screen's foot were never made at the largest
                    // system text on an iPhone SE, so they could not be scrolled to.
                    VStack(spacing: 0) {
                        ForEach(ReadingSize.offered, id: \.self) { sizeButton($0, scale: scale, chosen: selected == $0) }
                    }
                    // "New essays" (alerts) is gone until 1.1: it did nothing (App Review audit, item 3).

                    SheetHeading(text: "On this device")
                    SheetRow(words: Words.keepForOffline, rule: false)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("settings-offline")
                        .id(Page.offline)
                    KeepRow(set: .galleryPictures, title: Words.keepGallery, drag: drag, changed: refreshKept)
                    // The progress of a Keep is shown in the kept row itself ("Keeping, 15 of 29 files"), and the row says
                    // "Kept" only when it is done, so the rows and the line below agree (blind A20, C-15).
                    if model.storeFull {
                        SecondaryText(text: Text(Words.deviceFull), marks: false)   // drafted in sitting 1; shown now (review S-04)
                            .accessibilityIdentifier("device-full")
                    }
                    // Everything on the device for reading: what the app carries (every essay and experiment, with
                    // their files) and what it has fetched (Home's and the gallery's pictures, the gallery kept at
                    // full size) (blind C-18, C retest R2-C-03, DeviceSizes).
                    SecondaryText(text: Text("On this device now: \(Words.megabytes(model.deviceSizes.total))"), marks: false)   // Draft words, for the owner.
                        .accessibilityIdentifier("kept-size")
                        .onChange(of: model.keepProgress?.done) { _, _ in model.refreshKeptBytes() }
                    // "The app also keeps the essays you open and the three newest, …" is not shown in 1.0: every essay
                    // is in the app, so the line no longer told the truth (C retest R2-C-03; for the owner).

                    SheetHeading(text: Words.appName)
                    NavRow(title: "About Artificial Minds", first: true, drag: drag) {   // the mock's words
                        if model.readerPath.isEmpty { model.readerReturn = .settings; leaving(.about) }
                        model.open(URL(string: "https://artificial-minds.org/about/about.html")!); dismiss()
                    }
                    .id(Page.about)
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
                    NavRow(title: Words.privacyPolicy, drag: drag) {
                        if model.readerPath.isEmpty { model.readerReturn = .settings; leaving(.privacy) }
                        model.open(URL(string: "https://artificial-minds.org/privacy/privacy.html")!); dismiss()
                    }
                    .id(Page.privacy)
                    if AppModel.tracing {
                        // UI tests only: the trace's Send a message lines (the reader's trace label shows only in the reader).
                        Text(model.readerTrace.filter { $0.contains("send a message") }.suffix(3).joined(separator: "\n"))
                            .font(.system(size: 1)).opacity(0.01)
                            .accessibilityIdentifier("settings-trace")
                    }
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
        .presentationSizing(SettingsSizing(large: typeSize.isAccessibilitySize))
        .tint(Theme.ink)
        .background { KeyCatcher(escape: { dismiss() }).frame(width: 1, height: 1).accessibilityHidden(true) }   // Escape (B-19)
        .task { await refreshKeptAsync() }
    }

    private func sizeButton(_ step: Double, scale: Double, chosen: Bool) -> some View {
        let percent = Int((100 * step).rounded())
        let name = percent <= 100 ? "Standard" : percent <= 110 ? "Medium" : percent <= 120 ? "Large" : "Extra large"
        return Button { drag.tap { model.chooseSize(step, scale: scale) } } label: {
            SheetRow(words: name + " " + String(percent) + "%") { if chosen { SheetDot() } }
        }
        .buttonStyle(SheetPress())
        .accessibilityAddTraits(chosen ? .isSelected : [])
        .accessibilityIdentifier("size-" + String(percent))
    }

    @State private var keptSets: [KeepSet] = []
    private var anyKept: Bool { !keptSets.isEmpty }

    private func refreshKept() { Task { await refreshKeptAsync() } }
    private func refreshKeptAsync() async {
        model.refreshKeptBytes()
        guard let ledger = await model.fetcher?.currentLedger() else { return }
        keptSets = [KeepSet.galleryPictures].filter { ledger.keep.contains($0) }
    }
}

/// On an iPad Settings is the system's form sheet. At the accessibility text sizes that sheet holds a few words at a
/// time, so Settings then takes a page (Duet's B32). An iPhone's sheet has one size either way.
private struct SettingsSizing: PresentationSizing {
    var large: Bool
    func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
        large ? PagePresentationSizing.page.proposedSize(for: root, context: context)
              : FormPresentationSizing.form.proposedSize(for: root, context: context)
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

/// Keep controls appear in stages as the ledger and gallery originals are checked. The
/// first non-empty layout can be several rows shorter than the final Settings sheet.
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
    var rule = true
    var body: some View {
        SheetRow(words: title, rule: rule) {
            if icon == "am-open-external" { Text("Opens in Safari").sheetType(.small).accessibilityHidden(true) }
        } trailing: { SheetArrow(icon: icon, plays: plays) }
    }
}

struct NavRow: View {
    var title: String
    var first = false
    var drag: DragGuard
    var action: () -> Void
    @State private var plays = 0
    var body: some View {
        Button { drag.tap { plays += 1; action() } } label: { NavRowLabel(title: title, plays: plays, rule: !first) }.buttonStyle(SheetPress())
    }
}

struct KeepRow: View {
    @Environment(AppModel.self) private var model
    var set: KeepSet
    var title: String
    var drag: DragGuard
    var changed: () -> Void = {}
    @State private var kept: Bool?
    @State private var galleryCount: (available: Int, total: Int)?
    @State private var changing = false
    private var complete: Bool? {
        if self.set == .galleryPictures { return galleryCount.map { $0.available == $0.total } }
        return !model.incompleteSets.contains(set)
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // At the accessibility sizes the words "Keep" and "Remove" go under the row's, which then have its width and wrap by
        // whole words (tester A retest R2-a-10: "The gallery' / s pictures" beside the button at AX5 on the SE).
        let retry = kept == true && complete == false && !model.keepingSets.contains(set)
        let canKeep = model.online && !(retry && model.lowData)
        let stacked = typeSize.isAccessibilitySize || retry
        SheetRow(words: title) {
            if kept == true, model.keepingSets.contains(set), let p = model.keepProgress {
                Text(Words.keeping("\(p.done)", of: "\(p.total) files")).sheetType(.small)   // draft: the count, not yet bytes
                    .accessibilityIdentifier("keep-progress")
            } else if let size = model.index.flatMap({ OfflinePolicy.size(of: set, index: $0, measured: model.measuredKeepSizes) }) {
                // "Kept" only when the files arrived; a set with files missing reads as not kept and offers Keep again
                // (review S-05).
                // Kept, the row gives what is on the device, so the rows add up to the line under them.
                let whole = kept == true && complete == true
                let own = set == .galleryPictures ? model.deviceSizes.gallery : 0
                Text(whole ? Words.kept(Words.megabytes(own > 0 ? own : size)) : Words.megabytes(size)).sheetType(.small)
            }
            if retry, set == .galleryPictures, let count = galleryCount {
                // Keep the viewer's count visible after an incomplete pass, even offline.
                Text("\(Image(systemName: "exclamationmark.circle")) \(count.available) of \(count.total)").sheetType(.small)
                    .accessibilityLabel(Text("\(count.available) of \(count.total)"))
                    .accessibilityIdentifier("keep-gallery-available")
                ProgressView(value: Double(count.available), total: Double(count.total))
                    .tint(Theme.ink)
                    .accessibilityHidden(true)
            }
            if stacked { actions(retry: retry, canKeep: canKeep) }
        } trailing: {
            if !stacked { actions(retry: retry, canKeep: canKeep) }
        }
        .task(id: model.keepRevision) {
            let revision = model.keepRevision
            guard let fetcher = model.fetcher else { return }
            let ledger = await fetcher.currentLedger()
            guard !Task.isCancelled, revision == model.keepRevision, !changing else { return }
            kept = ledger.keep.contains(set)
            guard kept == true, set == .galleryPictures, let index = model.index, let store = model.store else { return }
            let available = await Task.detached(priority: .utility) {
                KeepPass.galleryAvailability(index: index, ledger: ledger, stored: store.has,
                                             carries: { fetcher.carries($0, hash: nil) })
            }.value
            guard !Task.isCancelled, revision == model.keepRevision, !changing else { return }
            galleryCount = available
        }
    }

    @ViewBuilder private func actions(retry: Bool, canKeep: Bool) -> some View {
        if let kept {
            // A failed Keep can be retried, or removed even without a connection. At the accessibility sizes the two words
            // stand one under the other, as far apart as the room that a finger has over and under each.
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2 * SheetGrid.gap))
                : AnyLayout(HStackLayout(spacing: SheetGrid.margin))
            layout {
                if !kept || retry {
                    word(Words.keep) { change(true) }.disabled(!canKeep).opacity(canKeep ? 1 : 0.6)
                }
                if kept { word(Words.remove) { change(false) } }
            }
            .disabled(changing)
        }
    }

    /// A word at the row's end, with a finger's room round it that the row does not grow by (blind B-20, C-17: the hit area
    /// was the word alone, 36 by 18).
    private func word(_ name: String, action: @escaping () -> Void) -> some View {
        Button { drag.tap(action) } label: {
            SheetLabel(text: name).fixedSize().frame(minWidth: 44, minHeight: 44, alignment: .trailing).contentShape(Rectangle())
        }
        .buttonStyle(SheetPress())
        .padding(.vertical, -SheetGrid.gap)
    }

    private func change(_ on: Bool) {
        guard !changing else { return }
        changing = true
        let set = self.set
        Task {
            await model.fetcher?.updateLedger { l in if on { l.keep.insert(set) } else { l.keep.remove(set) } }
            kept = on
            galleryCount = nil
            changing = false
            changed()
            model.planKeeping()
        }
    }
}
