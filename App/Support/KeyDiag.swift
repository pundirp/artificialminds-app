#if DEBUG
import SwiftUI
import UIKit
/// Temporary: what the keyboard and the safe areas do, for the test of h13.
@MainActor enum KeyDiag {
    static let mode = ProcessInfo.processInfo.environment["AM_H13"] ?? ""
    private static var last = ""
    private static let t0 = CACurrentMediaTime()
    static func log(_ s: String) {
        guard let p = ProcessInfo.processInfo.environment["AM_H13_LOG"] else { return }
        let line = "H13 \(String(format: "%.2f", CACurrentMediaTime() - t0)) \(s)\n"
        if let h = FileHandle(forWritingAtPath: p) { h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close() }
        else { try? Data(line.utf8).write(to: URL(fileURLWithPath: p)) }
    }
    static func r(_ f: CGRect) -> String { "\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))" }
    static func start() {
        guard ProcessInfo.processInfo.environment["AM_H13_LOG"] != nil else { return }
        for n in [UIResponder.keyboardWillShowNotification, UIResponder.keyboardDidShowNotification, UIResponder.keyboardWillHideNotification,
                  UIResponder.keyboardDidHideNotification, UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardDidChangeFrameNotification] {
            NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { x in
                let b = x.userInfo?[UIResponder.keyboardFrameBeginUserInfoKey] as? CGRect ?? .null, e = x.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect ?? .null
                let name = n.rawValue.replacingOccurrences(of: "UIKeyboard", with: "").replacingOccurrences(of: "Notification", with: "")
                MainActor.assumeIsolated { log("\(name) from \(b.isNull ? "-" : r(b)) to \(e.isNull ? "-" : r(e)) first \(UIResponder.am_current.map { String(describing: type(of: $0)) } ?? "none")") }
            }
        }
        CFNotificationCenterAddObserver(CFNotificationCenterGetLocalCenter(), nil, { _, _, n, _, info in
            guard let name = n?.rawValue as String?, name.lowercased().contains("keyboard") || name.contains("Rotat") || name.contains("InputView") else { return }
            if name.hasPrefix("UIKeyboardWill") || name.hasPrefix("UIKeyboardDid") { return }
            let keys = ((info as NSDictionary?)?.map { "\($0.key)=\($0.value)" } ?? []).joined(separator: "; ")
            MainActor.assumeIsolated { KeyDiag.log("other \(name) \(keys.prefix(700).replacingOccurrences(of: "\n", with: " "))") }
        }, nil, nil, .deliverImmediately)
        if mode == "poke" {
            NotificationCenter.default.addObserver(forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main) { _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { MainActor.assumeIsolated { poke() } }
            }
        }
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in MainActor.assumeIsolated { look() } }
    }
    static func poke() {
        guard let w = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else { return }
        let f = UITextField(frame: .zero); f.inputView = UIView(frame: .zero); f.inputAssistantItem.leadingBarButtonGroups = []; f.inputAssistantItem.trailingBarButtonGroups = []
        w.addSubview(f)
        log("poke begins \(f.becomeFirstResponder())")
        DispatchQueue.main.async { f.resignFirstResponder(); f.removeFromSuperview(); log("poke ends") }
    }
    static func look() {
        guard let w = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else { return }
        var s = "window \(Int(w.bounds.width))x\(Int(w.bounds.height)) guide \(r(w.keyboardLayoutGuide.layoutFrame)) first \(UIResponder.am_current.map { String(describing: type(of: $0)) } ?? "none")"
        var vc = w.rootViewController
        while let v = vc {
            s += " | \(String(describing: type(of: v)).prefix(28)) \(r(v.view.convert(v.view.bounds, to: nil))) inset \(Int(v.view.safeAreaInsets.bottom)) guide \(r(v.view.keyboardLayoutGuide.layoutFrame))\(v.isBeingDismissed ? " going" : "")"
            vc = v.presentedViewController
        }
        if s != last { last = s; log(s) }
    }
}
/// What SwiftUI itself takes for the keyboard's part at the bottom.
struct KeyDiagInset: View {
    var name: String
    var body: some View {
        GeometryReader { g in
            Color.clear.onChange(of: g.safeAreaInsets.bottom, initial: true) { _, b in KeyDiag.log("SwiftUI \(name) inset \(Int(b)) height \(Int(g.size.height))") }
        }.allowsHitTesting(false)
    }
}
#endif
