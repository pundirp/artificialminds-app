// hoverfilm.swift PORT OUT: the engine of Safari in a window of its own on GitHub's rented Mac, the site's copy in it, a mouse pointer over Home's cards, and a picture of the page
// as often as the engine gives one. OUT/<film>/<ms>.jpg. Touches no setting.
import AppKit
import WebKit
let port = CommandLine.arguments[1], base = CommandLine.arguments[2]
final class Win: NSWindow { override var canBecomeKey: Bool { true }; override var isKeyWindow: Bool { true }; override var isMainWindow: Bool { true }; override func constrainFrameRect(_ r: NSRect, to s: NSScreen?) -> NSRect { r } }
let app = NSApplication.shared; app.setActivationPolicy(.regular); app.activate(ignoringOtherApps: true)
let conf = WKWebViewConfiguration(); conf.websiteDataStore = .nonPersistent(); conf.applicationNameForUserAgent = "Version/27.0 Safari/605.1.15"
let win = Win(contentRect: NSRect(x: 0, y: 0, width: 1032, height: 1290), styleMask: [.borderless], backing: .buffered, defer: false)
let web = WKWebView(frame: win.contentView!.bounds, configuration: conf); web.autoresizingMask = [.width, .height]
if web.responds(to: NSSelectorFromString("_setWindowOcclusionDetectionEnabled:")) { web.setValue(false, forKey: "windowOcclusionDetectionEnabled") }
win.contentView!.addSubview(web); win.makeKeyAndOrderFront(nil); win.makeFirstResponder(web)
final class Nav: NSObject, WKNavigationDelegate { var done: (() -> Void)?; func webView(_ w: WKWebView, didFinish n: WKNavigation!) { done?(); done = nil } }
let nav = Nav(); web.navigationDelegate = nav
var at = NSPoint(x: 5, y: 5)
var how = 0
func move(_ x: Double, _ y: Double) { at = NSPoint(x: x, y: y)
    if how == 1 { let top = Double(NSScreen.screens[0].frame.height) - Double(win.frame.maxY); let p = CGPoint(x: x, y: top + y); CGWarpMouseCursorPosition(p); CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap); return }
    if how == 2, web.responds(to: NSSelectorFromString("_simulateMouseMove:")), let e = NSEvent.mouseEvent(with: .mouseMoved, location: NSPoint(x: x, y: Double(web.bounds.height) - y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: win.windowNumber, context: nil, eventNumber: 0, clickCount: 0, pressure: 0) { web.perform(NSSelectorFromString("_simulateMouseMove:"), with: e); return }
    if let e = NSEvent.mouseEvent(with: .mouseMoved, location: NSPoint(x: x, y: Double(web.bounds.height) - y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: win.windowNumber, context: nil, eventNumber: 0, clickCount: 0, pressure: 0) { web.mouseMoved(with: e) } }
func nap(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
@MainActor func js(_ s: String) async -> Any? { (try? await web.callAsyncJavaScript(s, arguments: [:], contentWorld: .page)) ?? nil }
@MainActor func middle(_ q: String) async -> NSPoint? { guard let a = await js("var r=document.querySelector('\(q)').getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2]") as? [Double] else { return nil }; return NSPoint(x: a[0], y: a[1]) }
var t0 = 0.0, dir = "", filming = false, shots = 0
func now() -> Double { (ProcessInfo.processInfo.systemUptime - t0) * 1000 }
@MainActor func begin(_ n: String) { dir = base + "/" + n; try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true); t0 = ProcessInfo.processInfo.systemUptime; filming = true; shots = 0
    Task { @MainActor in while filming { let ms = now(); let c = WKSnapshotConfiguration(); c.afterScreenUpdates = false; if n.hasPrefix("bar") { c.rect = CGRect(x: 0, y: 0, width: 1032, height: 440) } else if n.hasPrefix("title") { c.rect = CGRect(x: 0, y: 200, width: 1032, height: 900) }; c.snapshotWidth = NSNumber(value: n.hasPrefix("bar") ? 1032 : 860)
        if let i = try? await web.takeSnapshot(configuration: c) { let d = dir, k = (ms + now()) / 2; shots += 1
            var r = NSRect(origin: .zero, size: i.size); if let g = i.cgImage(forProposedRect: &r, context: nil, hints: nil) { DispatchQueue.global().async { try? NSBitmapImageRep(cgImage: g).representation(using: .jpeg, properties: [.compressionFactor: 0.72])?.write(to: URL(fileURLWithPath: d + String(format: "/%05d.jpg", Int(k)))) } } }
        await nap(0.018) } } }
@MainActor func glide(_ x: Double, _ y: Double) async { let a = at; for i in 1...14 { let f = Double(i) / 14; move(a.x + (x - a.x) * f, a.y + (y - a.y) * f); await nap(0.014) } }
@MainActor func film(_ n: String, _ over: [String], rest: Double = 1.3) async {
    move(5, Double(web.bounds.height) - 5); await nap(0.8); begin(n); await nap(0.5); var said: [String] = []
    for q in over { guard let p = await middle(q) else { said.append(q + " none"); continue }; let t = now(); await glide(p.x, p.y); await nap(rest)
        let c = await js("var b=document.querySelector('\(q)').closest('.col')||document.querySelector('\(q)'),t=b.querySelector('.c-title')||b;var p=b.querySelector('.c-slice > img,.fxu img,.sx img');return [getComputedStyle(t).color,p?getComputedStyle(p).scale:'',b.matches(':hover')]")
        said.append("\(q) at \(Int(t)) ms " + "\(c ?? "")".replacingOccurrences(of: "\n", with: " ")) }
    let t = now(); await glide(5, Double(web.bounds.height) - 5); await nap(0.9); filming = false; await nap(0.3); print("HOVER \(n): \(shots) pictures; \(said.joined(separator: "; ")); away at \(Int(t)) ms") }
@MainActor func load(_ w: Double, _ h: Double) async { win.setFrame(NSRect(x: 0, y: 0, width: w, height: h), display: true); await withCheckedContinuation { c in nav.done = { c.resume() }; web.load(URLRequest(url: URL(string: "http://127.0.0.1:\(port)/index.html")!)) }; await nap(5)
    print("HOVER page", await js("return [innerWidth,innerHeight,devicePixelRatio,matchMedia('(prefers-reduced-motion:reduce)').matches,matchMedia('(hover:hover) and (pointer:fine)').matches]") ?? "") }
Task { @MainActor in
    await load(1032, 1290)
    for h in 0...2 { how = h; NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: win); await nap(0.5); move(5, 1200); await nap(0.3)
        if let p = await middle("#b-2") { await glide(p.x, p.y); await nap(0.7) }
        let m = (await js("return [document.querySelector('#b-2').matches(':hover')?1:0,document.hasFocus()?1:0]") as? [Int]) ?? []
        print("HOVER way \(h): reaches the card, page has focus: \(m) app active \(app.isActive) screen \(NSScreen.screens[0].frame.size)"); if m.first == 1 { break }
        if h == 2 { exit(3) } }
    for k in 1...2 {
        await load(1032, 1290); await film("bands\(k)", ["#b-2", "#b-5", "#b-1", "#b-12"])
        await film("bar\(k)", [".am-band-home", ".am-band-btn .am-lens", ".am-band-share", ".am-burger", ".sitemap-link"])
        _ = await js("document.querySelector('#b-2').click()"); await nap(1.5); await film("title\(k)", ["#col-2 .title a", "#b-4"])
        await load(1376, 970); await film("columns\(k)", ["#b-2", "#b-5", "#b-1", "#b-12"])
        _ = await js("document.querySelector('#b-2').click()"); await nap(1.5); await film("sliver\(k)", ["#col-2 .title a", "#b-6"])
    }
    await nap(1); exit(0)
}
app.run()
