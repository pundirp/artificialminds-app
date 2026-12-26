#if DEBUG
import SwiftUI
import UIKit

/// UI tests only (`-uiTestingAdjust`): does to a control what VoiceOver does when a reader swipes up or down on it or taps it twice, and shows what
/// VoiceOver is given. The test tool has no way to do either: its own `adjust` moves a finger. The control is found among the
/// elements that the system hands to VoiceOver, so one that VoiceOver cannot reach is not found here.
struct AdjustProbe: View {
    var id: String
    @State private var seen = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(["up", "down", "press"], id: \.self) { way in
                Button { go(way) } label: { Color.clear.frame(width: 120, height: 44).contentShape(Rectangle()) }
                    .buttonStyle(.plain).accessibilityLabel(Text(verbatim: "adjust " + way)).accessibilityIdentifier("adjust-" + way)
            }
            Text(verbatim: seen).font(.system(size: 1)).opacity(0.01).accessibilityIdentifier("adjust-seen")
        }
    }

    private func go(_ way: String) {
        var visited = Set<ObjectIdentifier>()
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        let found = windows.lazy.compactMap { find($0, &visited) }.first
        guard let found else { seen = "not found"; return }
        switch way {
        case "up": found.accessibilityIncrement()
        case "down": found.accessibilityDecrement()
        default: _ = found.accessibilityActivate()
        }
        // The value is there once the screen has been drawn anew.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            var visited = Set<ObjectIdentifier>()
            guard let now = windows.lazy.compactMap({ find($0, &visited) }).first else { seen = "gone"; return }
            seen = [now.accessibilityLabel ?? "", now.accessibilityValue ?? "", now.accessibilityTraits.contains(.adjustable) ? "adjustable" : now.accessibilityTraits.contains(.toggleButton) ? "switch" : "fixed"].joined(separator: ", ")
        }
    }

    private func find(_ o: NSObject, _ visited: inout Set<ObjectIdentifier>) -> NSObject? {
        guard visited.insert(ObjectIdentifier(o)).inserted else { return nil }
        let name = NSSelectorFromString("accessibilityIdentifier")
        if o.isAccessibilityElement, o.responds(to: name), o.perform(name)?.takeUnretainedValue() as? String == id { return o }
        var inside = (o.accessibilityElements ?? []).compactMap { $0 as? NSObject }
        if inside.isEmpty {
            let n = o.accessibilityElementCount()
            if n > 0, n < 1000 { inside = (0..<n).compactMap { o.accessibilityElement(at: $0) as? NSObject } }
        }
        if let v = o as? UIView { inside += v.subviews }
        for x in inside { if let found = find(x, &visited) { return found } }
        return nil
    }
}
#endif
