import SwiftUI
import WebKit
/// The walker's own small app. Without an address it is empty. With one it shows a page of the site's copy in a web view set as the
/// app's experiment screen sets its own: under a bar, to the screen's foot, and ending at the keyboard's top while one is up.
@main struct Duet14App: App {
    var body: some Scene { WindowGroup {
        if let t = ProcessInfo.processInfo.environment["DUET_PAGE"], let u = URL(string: t) { Room(url: u) } else { Text("Duet") }
    } }
}
struct Room: View {
    let url: URL
    @State private var keys = false
    var body: some View {
        NavigationStack {
            ZStack { Web(url: url).ignoresSafeArea(.container, edges: .bottom) }
                .ignoresSafeArea(keys ? [] : .keyboard, edges: .bottom)
                .navigationTitle("Experiment").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") {} } }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { n in
            guard let f = n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect, let w = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else { return }
            let there = w.convert(f, from: w.screen.coordinateSpace), seen = there.intersection(w.bounds), now = !seen.isNull && seen.height > 1 && there.maxY >= w.bounds.maxY - 1
            if now != keys { withAnimation(.easeOut(duration: 0.25)) { keys = now } }
        }
    }
}
struct Web: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let c = WKWebViewConfiguration()
        let css = ".runhead, nav.topnav, p.backnav, .am-band, #am-mini { display: none !important; } html, body { overflow-x: clip !important; }"
        c.userContentController.addUserScript(WKUserScript(source: "(function(){var s=document.createElement('style');s.textContent='\(css)';(document.head||document.documentElement).appendChild(s);})();", injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .defaultClient))
        let w = WKWebView(frame: .zero, configuration: c)
        w.allowsBackForwardNavigationGestures = false; w.allowsLinkPreview = false; w.isOpaque = false; w.backgroundColor = .white
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.load(URLRequest(url: url)); return w
    }
    func updateUIView(_ w: WKWebView, context: Context) {}
}
