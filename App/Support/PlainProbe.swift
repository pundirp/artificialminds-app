import SwiftUI
import UIKit
import ObjectiveC

/// Scratch, never merge: a sheet and a cover of iOS alone, with none of the app's own code round them, and when a finger reaches the app.
@MainActor enum PlainLog {
    private static var lines: [String] = [], hooked = false
    static weak var label: UIView?
    static func add(_ s: String) {
        lines.append("\(Int(Date().timeIntervalSince1970 * 1000) % 1_000_000) \(s)")
        label?.accessibilityLabel = String(lines.joined(separator: "\n").suffix(1500))
    }
    static func hook() {
        guard !hooked else { return }
        hooked = true
        typealias A = @convention(c) (UIApplication, Selector, UIEvent) -> Void
        let a = #selector(UIApplication.sendEvent(_:))
        guard let m = class_getInstanceMethod(UIApplication.self, a) else { return }
        let own = unsafeBitCast(method_getImplementation(m), to: A.self)
        let block: @convention(block) (UIApplication, UIEvent) -> Void = { w, e in
            for t in e.allTouches ?? [] where t.phase == .began {
                add("app down on \(t.view.map { String(String(describing: type(of: $0)).prefix(30)) } ?? "none")")
            }
            own(w, a, e)
        }
        method_setImplementation(m, imp_implementationWithBlock(block))
    }
}

struct PlainLabel: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        PlainLog.hook()
        let l = UIView()
        l.isAccessibilityElement = true
        l.accessibilityIdentifier = "plain-log"
        l.accessibilityTraits = .staticText
        PlainLog.label = l
        PlainLog.add("ready")
        return l
    }
    func updateUIView(_ v: UIView, context: Context) {}
}

struct PlainFinder: UIViewControllerRepresentable {
    final class Finder: UIViewController {
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); PlainLog.add("will appear") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); PlainLog.add("DID APPEAR") }
    }
    func makeUIViewController(context: Context) -> Finder { Finder() }
    func updateUIViewController(_ f: Finder, context: Context) {}
}

struct PlainProbe: View {
    @State private var sheet = false
    @State private var cover = false
    var body: some View {
        VStack(spacing: 40) {
            Button("Open sheet") { sheet = true }.frame(height: 60)
            Button("Open cover") { cover = true }.frame(height: 60)
            PlainLabel().frame(width: 4, height: 4)
        }
        .sheet(isPresented: $sheet) { PlainScreen() }
        .fullScreenCover(isPresented: $cover) { PlainScreen() }
    }
}

struct PlainScreen: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack {
            HStack { Spacer(); Button("Close") { PlainLog.add("the button's action"); dismiss() }.frame(width: 60, height: 44) }.padding()
            Spacer()
        }
        .background { PlainFinder().frame(width: 1, height: 1) }
    }
}
