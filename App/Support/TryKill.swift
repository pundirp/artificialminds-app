#if DEBUG
import UIKit
import WebKit
import AMCore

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
        for name in ["am.try.ask", "am.try.fail", "am.try.ask.300", "am.try.ask.700", "am.try.ask.1100", "am.try.top.ask", "am.try.tell", "am.try.meter.on", "am.try.meter.off"] {
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, name, _, _ in
                let said = name.map { $0.rawValue as String } ?? ""
                DispatchQueue.main.async { MainActor.assumeIsolated { TryKill.heard(said) } }
            }, name as CFString, nil, .deliverImmediately)
        }
    }

    private static func heard(_ said: String) {
        guard let model else { return }
        switch said {
        case "am.try.meter.on": meter = Meter(); return
        case "am.try.meter.off": meter?.stop(); show("METER " + (meter?.words ?? "none")); meter = nil; return
        case "am.try.tell": show(state(model)); return
        case "am.try.fail": model.noteNetworkFailure(NetError.offline); return
        case "am.try.top.ask":
            // What a tap on the chosen tab does, and the site's list in the middle of the way to the top.
            model.backToTop = BackToTop(tab: model.tab, count: model.backToTop.count + 1)
            Task { try? await Task.sleep(for: .milliseconds(90)); await model.refresh(force: true); show(state(model)) }
        default:
            let wait = Int(said.split(separator: ".").last ?? "") ?? 0
            Task { try? await Task.sleep(for: .milliseconds(wait)); await model.refresh(force: true); show(state(model)) }
        }
    }

    private static var counts: [String: Int] = [:]
    /// Every request that the app makes, those that fail too.
    static func count(_ name: String) { if ["app.json", "search-index.json", "favicon-brain.ico"].contains(name) { counts[name, default: 0] += 1 } }

    private static func state(_ model: AppModel) -> String {
        var lists: [String] = []
        func walk(_ v: UIView) {
            if let l = v as? UIScrollView, l.window != nil, l.bounds.height > 200, l.contentSize.height > l.bounds.height + 40 {
                let low = -l.adjustedContentInset.top, high = max(low, l.contentSize.height + l.adjustedContentInset.bottom - l.bounds.height)
                lists.append("offset \(Int(l.contentOffset.y)) of \(Int(low)) to \(Int(high))" + (l.contentOffset.y > high + 1 ? " PAST THE END" : ""))
            }
            v.subviews.forEach(walk)
        }
        window.map(walk)
        return "TELL tried \(counts.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")), pieces \(model.index?.pieces.count ?? -1), pictures \(model.index?.pictures.count ?? -1), online \(model.online), lists: \(lists.joined(separator: "; "))"
    }
    private static var window: UIWindow? { UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { $0.isKeyWindow } }
    private static let label = UILabel()
    private static func show(_ words: String) {
        label.text = words; label.accessibilityIdentifier = "try-words"; label.isAccessibilityElement = true
        label.font = .systemFont(ofSize: 1); label.alpha = 0.02; label.isUserInteractionEnabled = false
        label.frame = CGRect(x: 0, y: 0, width: 4, height: 4)
        let w = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first
        if label.superview !== w { w?.addSubview(label) }
        w?.bringSubviewToFront(label)
    }
    private static var meter: Meter?

    /// Every frame of the screen that the main thread was in time for, between two signals.
    @MainActor final class Meter: NSObject {
        private var link: CADisplayLink?, last: CFTimeInterval = 0, all: [Double] = [], began = CACurrentMediaTime(), busy = clock()
        override init() {
            super.init()
            link = CADisplayLink(target: self, selector: #selector(tick))
            link?.add(to: .main, forMode: .common)
        }
        @objc private func tick(_ l: CADisplayLink) { if last > 0 { all.append((l.timestamp - last) * 1000) }; last = l.timestamp }
        func stop() { link?.invalidate(); link = nil }
        var words: String {
            let s = all.sorted()
            func at(_ q: Double) -> String { s.isEmpty ? "-" : String(format: "%.1f", s[min(s.count - 1, Int(Double(s.count) * q))]) }
            return String(format: "%.1f s, %d frames, over 25 ms %d, over 50 ms %d, over 100 ms %d, lost %.0f ms, processor %.2f s", CACurrentMediaTime() - began, s.count, s.filter { $0 > 25 }.count, s.filter { $0 > 50 }.count, s.filter { $0 > 100 }.count,
                          s.map { max(0, $0 - 17) }.reduce(0, +), Double(clock() - busy) / Double(CLOCKS_PER_SEC)) + ", median \(at(0.5)), 95th \(at(0.95)), longest \(at(1))"
        }
    }
}
#endif
