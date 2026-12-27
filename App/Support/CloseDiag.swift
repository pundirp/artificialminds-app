import SwiftUI
import UIKit
import ObjectiveC

/// Scratch, never merge: a timeline of one finger, one button and one screen.
@MainActor enum CloseDiag {
    private static let zero = CACurrentMediaTime()
    private static var lines: [String] = []
    private static var hooked = false
    static var cure: Bool { TestSwitch.force("CLOSECURE") }

    static func add(_ s: String) {
        lines.append("\(Int((CACurrentMediaTime() - zero) * 1000)) \(s)")
        if lines.count > 60 { lines.removeFirst(lines.count - 60) }
        label?.accessibilityLabel = text
    }
    static weak var label: UIView?
    static var text: String { String(lines.joined(separator: "\n").suffix(1900)) }

    /// What is on its way up or down: P presented, B being presented, D being dismissed.
    static var covers: String {
        var out = ""
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for w in scene.windows {
                var c = w.rootViewController?.presentedViewController
                while let v = c {
                    out += v.isBeingPresented ? "B" : v.isBeingDismissed ? "D" : "P"
                    c = v.presentedViewController
                }
            }
        }
        return out.isEmpty ? "-" : out
    }

    static func press(_ what: String, _ f: @escaping () -> Void) {
        add("ACTION \(what), covers \(covers)")
        guard cure, covers.contains("B") else { return f() }
        Task {
            for _ in 0..<200 where covers.contains("B") { try? await Task.sleep(for: .milliseconds(30)) }
            add("the cure runs, covers \(covers)")
            f()
        }
    }

    private static func saw(_ e: UIEvent, _ who: String) {
        for t in e.allTouches ?? [] where t.phase == .began || t.phase == .ended || t.phase == .cancelled {
            let p = t.location(in: nil), v = t.view.map { String(String(describing: type(of: $0)).prefix(30)) } ?? "none"
            add("\(who) \(t.phase == .began ? "down" : t.phase == .ended ? "up" : "cancelled") \(Int(p.x)),\(Int(p.y)) on \(v), covers \(covers)")
        }
    }

    static func hook() {
        guard !hooked else { return }
        hooked = true
        typealias W = @convention(c) (UIWindow, Selector, UIEvent) -> Void
        typealias A = @convention(c) (UIApplication, Selector, UIEvent) -> Void
        let s = #selector(UIWindow.sendEvent(_:)), a = #selector(UIApplication.sendEvent(_:))
        if let m = class_getInstanceMethod(UIWindow.self, s) {
            let own = unsafeBitCast(method_getImplementation(m), to: W.self)
            let block: @convention(block) (UIWindow, UIEvent) -> Void = { w, e in saw(e, "win"); own(w, s, e) }
            method_setImplementation(m, imp_implementationWithBlock(block))
        }
        if let m = class_getInstanceMethod(UIApplication.self, a) {
            let own = unsafeBitCast(method_getImplementation(m), to: A.self)
            let block: @convention(block) (UIApplication, UIEvent) -> Void = { w, e in saw(e, "app"); own(w, a, e) }
            method_setImplementation(m, imp_implementationWithBlock(block))
        }
    }
}

struct CloseDiagLabel: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        CloseDiag.hook()
        let l = UIView()
        l.isUserInteractionEnabled = false
        l.isAccessibilityElement = true
        l.accessibilityIdentifier = "close-diag"
        l.accessibilityTraits = .staticText
        CloseDiag.label = l
        CloseDiag.add("the label is made")
        return l
    }
    func updateUIView(_ v: UIView, context: Context) {}
}

struct CloseDiagFinder: UIViewControllerRepresentable {
    var name: String
    final class Finder: UIViewController {
        var name = ""
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); CloseDiag.add("\(name) will appear, animated \(a)") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); CloseDiag.add("\(name) DID APPEAR, covers \(CloseDiag.covers)") }
        override func viewWillDisappear(_ a: Bool) { super.viewWillDisappear(a); CloseDiag.add("\(name) will disappear") }
        override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); CloseDiag.add("\(name) did disappear") }
    }
    func makeUIViewController(context: Context) -> Finder { let f = Finder(); f.name = name; return f }
    func updateUIViewController(_ f: Finder, context: Context) {}
}
