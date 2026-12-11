import SwiftUI
import AMCore

/// Settings, as the mock draws it (round 9): Text size with its two buttons, Keep for offline with the
/// sizes shown before anything starts (Guideline 4.2.3) and what the app keeps by itself, then About, Send a message
/// (the app's own form) and the privacy policy (in the reader).
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(Words.textSize).font(Theme.sans(17)).foregroundStyle(Theme.ink)
                        Spacer()
                        HStack(spacing: 0) {
                            Button { model.textStep = max(1.0, model.textStep - 0.05) } label: {
                                Text("A").font(.system(size: 14)).frame(width: 44, height: 44).contentShape(Rectangle())
                            }
                            .accessibilityLabel(Text("Smaller"))   // Draft words.
                            Rectangle().fill(Theme.hair).frame(width: 1, height: 18)
                            Button { model.textStep = min(2.0, model.textStep + 0.05) } label: {
                                Text("A").font(.system(size: 20)).frame(width: 44, height: 44).contentShape(Rectangle())
                            }
                            .accessibilityLabel(Text("Larger"))    // Draft words.
                        }
                        .foregroundStyle(Theme.ink)
                        .background(Capsule().fill(Theme.tint))
                    }
                    .settingsRow()
                    // "New essays" (alerts) is gone until 1.1: it did nothing (App Review audit, item 3).

                    SmallCapsLabel(text: Words.keepForOffline).padding(.top, 26).padding(.bottom, 2)
                    KeepRow(set: .essaysAndExperiments, title: Words.keepEssays).settingsRow()
                    KeepRow(set: .galleryPictures, title: Words.keepGallery).settingsRow()
                    if let p = model.keepProgress {
                        Text(Words.keeping("\(p.done)", of: "\(p.total) files"))   // draft: the count, not yet bytes
                            .font(Theme.sans(15)).foregroundStyle(Theme.inkSoft)
                            .padding(.top, 10)
                            .accessibilityIdentifier("keep-progress")
                    }
                    // What the store holds now, all of it: the reader sees the cost of what is kept.
                    Text("On this device now: \(Words.megabytes(model.keptBytes))")   // Draft words, for the owner.
                        .font(Theme.sans(15)).foregroundStyle(Theme.ink)
                        .padding(.top, 10)
                        .accessibilityIdentifier("kept-size")
                    if let index = model.index {
                        let bytes = OfflinePolicy.newest(index).compactMap(\.bytes).reduce(0, +)
                        Text(Words.keptByItself(Words.megabytes(bytes)))
                            .font(Theme.sans(15)).foregroundStyle(Theme.inkSoft)
                            .padding(.vertical, 14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .overlay(alignment: .bottom) { Rectangle().fill(Theme.hair).frame(height: 1) }
                    }

                    NavRow(title: "About Artificial Minds") {   // the mock's words
                        model.readerReturn = .settings; model.open(URL(string: "https://artificial-minds.org/about/about.html")!); dismiss()
                    }
                    .padding(.top, 8)
                    switch Provisional.messageRoute {
                    case .safari:
                        // Owner's decision (NOTES, sitting 7): the About page's form, in Safari.
                        Button { openURL(Provisional.messageFormURL) } label: { NavRowLabel(title: Words.sendMessage, icon: "am-open-external") }
                            .buttonStyle(.plain)
                            .accessibilityHint("Opens in Safari")
                    case .inApp:
                        NavigationLink { MessageView() } label: { NavRowLabel(title: Words.sendMessage) }
                            .buttonStyle(.plain)
                    }
                    NavRow(title: Words.privacyPolicy) {
                        model.readerReturn = .settings; model.open(URL(string: "https://artificial-minds.org/privacy/privacy.html")!); dismiss()
                    }
                }
                .padding(.horizontal, CGFloat(Layout.side))
                .padding(.bottom, 32)
            }
            .background(Theme.paper)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    SmallCapsLabel(text: Words.settings, color: Theme.ink)
                        .font(Theme.serif(17, relativeTo: .headline).lowercaseSmallCaps())
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() }.fontWeight(.semibold) }   // the mock's word
            }
        }
        .tint(Theme.ink)
    }
}

private struct SettingsRow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .overlay(alignment: .bottom) { Rectangle().fill(Theme.hair).frame(height: 1) }
    }
}

extension View {
    func settingsRow() -> some View { modifier(SettingsRow()) }
}

struct NavRowLabel: View {
    var title: String
    /// The chevron, or the opens-outside icon for a row that leaves the app.
    var icon = "am-chevron-right"
    var body: some View {
        HStack {
            Text(title).font(Theme.sans(17)).foregroundStyle(Theme.ink)
            Spacer()
            InkIcon(icon, size: 18).foregroundStyle(Theme.grey)
        }
        .settingsRow()
        .contentShape(Rectangle())
    }
}

struct NavRow: View {
    var title: String
    var action: () -> Void
    var body: some View {
        Button(action: action) { NavRowLabel(title: title) }.buttonStyle(.plain)
    }
}

struct KeepRow: View {
    @Environment(AppModel.self) private var model
    var set: KeepSet
    var title: String
    @State private var kept = false

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(Theme.sans(17)).foregroundStyle(Theme.ink)
                if let size = model.index.flatMap({ OfflinePolicy.size(of: set, index: $0, measured: model.measuredKeepSizes) }) {
                    Text(kept ? Words.kept(Words.megabytes(size)) : Words.megabytes(size))
                        .font(Theme.sans(15)).foregroundStyle(Theme.grey)
                }
            }
            Spacer()
            if kept {
                Button(Words.remove, role: .destructive) { change(false) }
                    .font(Theme.sans(15, weight: .semibold))
                    .padding(.horizontal, 14).frame(minHeight: 44)
                    .background(Capsule().fill(Theme.tint))
            } else {
                Button(Words.keep) { change(true) }.disabled(!model.online)
                    .font(Theme.sans(15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 14).frame(minHeight: 44)
                    .background(Capsule().fill(Theme.tint))
            }
        }
        .task { kept = await model.fetcher?.currentLedger().keep.contains(set) ?? false }
    }

    private func change(_ on: Bool) {
        let set = self.set
        Task {
            await model.fetcher?.updateLedger { l in if on { l.keep.insert(set) } else { l.keep.remove(set) } }
            kept = on
            model.planKeeping()
        }
    }
}
