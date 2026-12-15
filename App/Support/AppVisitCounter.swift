import Foundation
import SwiftUI
import WebKit
import AMCore

/// The site's visit counter in the reader (the owner's decision of 14 December 2026, 21:42): AMCore's VisitCounter
/// with the app's build flags, the app's copy of count.js, and the scripts the page's own world gets. Read once.
/// Version 1 is in mode off on every build (`BuildFlags.countVisitsOnDevices`, Pundir, 15 December 2026).
@MainActor
enum AppVisitCounter {
    static let mode: VisitCounter.Mode = VisitCounter.mode(AppBuildFlags.current)

    /// count.js from the bundle, served only when the mode runs it and the copy matches its hash.
    static let script: Data? = {
        guard mode.runsScript,
              let url = Bundle.main.url(forResource: VisitCounter.scriptResource, withExtension: VisitCounter.scriptResourceExtension,
                                        subdirectory: VisitCounter.scriptResourceFolder),
              let data = try? Data(contentsOf: url), SHA256Hex.hash(data) == VisitCounter.scriptSHA256 else { return nil }
        return data
    }()

    /// The page-world scripts for every page, essay or experiment: the label (with the counter's own no_onload when
    /// the mode is off), and in a dry run the hook that hands the count to the app and drops it.
    static var userScripts: [WKUserScript] {
        var list = [WKUserScript(source: VisitLabel.script(label: AppVisitLabel.label, counting: mode.runsScript),
                                 injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page)]
        if mode == .dryRun {
            list.append(WKUserScript(source: VisitCounter.dryRunHook, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page))
        }
        return list
    }
}

/// UI tests only: the count trace as a hidden label ("count-trace"), first line "counts: <n> | count.js served: <m> |
/// mode: <mode> | rule lists: <each mode ok or failed>", then one line per count.
/// Drawn on Home, in the reader and in an experiment, so a test reads it on whichever screen is in front.
struct CountTraceLabel: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Text((["counts: \(model.countTrace.count) | count.js served: \(model.counterScriptServed) | mode: \(AppVisitCounter.mode.rawValue) | rule lists: \(model.ruleCheck.sorted().joined(separator: ", "))"]
              + model.countTrace).joined(separator: "\n"))
            .font(.system(size: 1)).opacity(0.01).allowsHitTesting(false)
            .accessibilityIdentifier("count-trace")
    }
}
