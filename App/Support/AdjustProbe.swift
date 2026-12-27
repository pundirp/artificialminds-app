#if DEBUG
import SwiftUI
import UIKit

/// UI tests only (`-uiTestingAdjust`): does to a control what VoiceOver does when a reader swipes up or down on it or taps it twice, and shows what
/// VoiceOver is given. The test tool has no way to do either: its own `adjust` moves a finger. The control is found among the
/// elements that the system hands to VoiceOver, so one that VoiceOver cannot reach is not found here.
struct AdjustProbe: View {
    var id: String
    @State private var seen = ""
    /// The name of everything on the screen that VoiceOver stops at, one in each line.
    @State private var all = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(["up", "down", "press"], id: \.self) { way in
                Button { go(way) } label: { Color.clear.frame(width: 120, height: 44).contentShape(Rectangle()) }
                    .buttonStyle(.plain).accessibilityLabel(Text(verbatim: "adjust " + way)).accessibilityIdentifier("adjust-" + way)
            }
            Text(verbatim: seen).font(.system(size: 1)).opacity(0.01).accessibilityIdentifier("adjust-seen")
            Text(verbatim: all).font(.system(size: 1)).opacity(0.01).accessibilityIdentifier("adjust-all")
        }
    }

    private func go(_ way: String) {
        guard let found = stops().first(where: { name($0) == id }) else { seen = "not found"; return }
        switch way {
        case "up": found.accessibilityIncrement()
        case "down": found.accessibilityDecrement()
        default: _ = found.accessibilityActivate()
        }
        // The value is there once the screen has been drawn anew.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            let now = stops()
            all = now.filter { name($0)?.hasPrefix("adjust-") != true }.map { $0.accessibilityLabel ?? "" }.joined(separator: "\n")
            guard let it = now.first(where: { name($0) == id }) else { seen = "gone"; return }
            let traits = it.accessibilityTraits
            seen = [it.accessibilityLabel ?? "", it.accessibilityValue ?? "",
                    traits.contains(.adjustable) ? "adjustable" : traits.contains(.toggleButton) ? "switch" : "fixed"].joined(separator: ", ")
        }
    }

    private func name(_ o: NSObject) -> String? {
        let asked = NSSelectorFromString("accessibilityIdentifier")
        return o.responds(to: asked) ? o.perform(asked)?.takeUnretainedValue() as? String : nil
    }

    /// What VoiceOver stops at, from the window down: an element, and nothing inside one.
    private func stops() -> [NSObject] {
        var out: [NSObject] = [], left = 4000
        func walk(_ o: NSObject, _ deep: Int) {
            left -= 1
            guard left > 0, deep < 60 else { return }
            if o.isAccessibilityElement { out.append(o); return }
            if let v = o as? UIView, v.isHidden || v.accessibilityElementsHidden { return }
            var inside = (o.accessibilityElements ?? []).compactMap { $0 as? NSObject }
            if inside.isEmpty, let v = o as? UIView { inside = v.subviews }
            for x in inside { walk(x, deep + 1) }
        }
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) { for w in scene.windows { walk(w, 0) } }
        return out
    }
}
#endif
