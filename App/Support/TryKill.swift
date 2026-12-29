#if DEBUG
import Foundation
import WebKit

/// Scratch, never merge: a tester's signals from outside the app. They end the page processes, or ask the site for its list.
@MainActor
enum TryKill {
    static let all = NSHashTable<WKWebView>.weakObjects()
    private static var on = false
    private static weak var model: AppModel?

    static func listen(_ m: AppModel) {
        guard !on, TestSwitch.uiTesting else { return }
        on = true
        model = m
        for name in ["am.try.kill", "am.try.kill.shown", "am.try.kill.hidden", "am.try.ask"] {
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, name, _, _ in
                let said = name.map { $0.rawValue as String } ?? ""
                DispatchQueue.main.async { MainActor.assumeIsolated { TryKill.heard(said) } }
            }, name as CFString, nil, .deliverImmediately)
        }
    }

    private static func heard(_ said: String) {
        guard let model else { return }
        if said == "am.try.ask" {
            Task {
                await model.refresh(force: true)
                model.trace("killing nothing: TRY asked, the list has \(model.index?.pieces.count ?? -1) pieces")
            }
            return
        }
        let sel = NSSelectorFromString("_killWebContentProcess")
        var n = 0
        for web in all.allObjects where web.responds(to: sel) {
            if said.hasSuffix(".shown"), web.window == nil { continue }
            if said.hasSuffix(".hidden"), web.window != nil { continue }
            _ = web.perform(sel)
            n += 1
        }
        model.trace("killing TRY \(n) of \(all.allObjects.count) (\(said))")
    }
}
#endif
