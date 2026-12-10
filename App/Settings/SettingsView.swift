import SwiftUI
import AMCore

/// Settings: text size, Keep for offline with sizes shown before anything starts (Guideline 4.2.3),
/// About, Send a message and the privacy policy.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            List {
                Section(Words.textSize) {
                    Stepper(value: $model.textStep, in: 1.0...2.0, step: 0.05) {
                        Text("\(Int((model.textStep * 100).rounded())) %")   // Draft display, for the owner.
                    }
                }
                Section(Words.keepForOffline) {
                    KeepRow(set: .essaysAndExperiments, title: Words.keepEssays)
                    KeepRow(set: .galleryPictures, title: Words.keepGallery)
                }
                Section {
                    Button(Words.about) { model.open(URL(string: "https://artificial-minds.org/about/about.html")!); dismiss() }
                    // Plan, section 1: Send a message opens the contact page in Safari, so the privacy
                    // label lists no contact data. The mock's native form (round 9) is not built.
                    Button(Words.sendMessage) { UIApplication.shared.open(URL(string: "https://artificial-minds.org/about/about.html#message")!) }
                    Button(Words.privacyPolicy) { model.open(URL(string: "https://artificial-minds.org/privacy/privacy.html")!); dismiss() }
                }
            }
            .navigationTitle(Words.settings)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(Words.close) { dismiss() } } }
        }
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
                Text(title)
                if let size = model.index.flatMap({ OfflinePolicy.size(of: set, index: $0) }) {
                    Text(kept ? Words.kept(Words.megabytes(size)) : Words.megabytes(size))
                        .font(.system(size: 15)).foregroundStyle(Theme.grey)
                }
            }
            Spacer()
            if kept {
                Button(Words.remove, role: .destructive) { change(false) }
            } else {
                Button(Words.keep) { change(true) }.disabled(!model.online)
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
