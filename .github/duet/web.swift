// web.swift: the Mac's own web engine (the one that Safari uses) in a window of its own that nobody sees. One JSON line in, one JSON line out.
// It touches no setting, no Safari window and no file outside the job.
import AppKit
import WebKit
final class Win: NSWindow { override var canBecomeKey: Bool { true }; override func constrainFrameRect(_ r: NSRect, to s: NSScreen?) -> NSRect { r } }
let app = NSApplication.shared; app.setActivationPolicy(.accessory)
let conf = WKWebViewConfiguration(); conf.websiteDataStore = .nonPersistent(); conf.applicationNameForUserAgent = "Version/27.0 Safari/605.1.15"
let win = Win(contentRect: NSRect(x: -9000, y: 100, width: 1280, height: 720), styleMask: [.borderless], backing: .buffered, defer: false)
let web = WKWebView(frame: win.contentView!.bounds, configuration: conf); web.autoresizingMask = [.width, .height]
if web.responds(to: NSSelectorFromString("_setWindowOcclusionDetectionEnabled:")) { web.setValue(false, forKey: "windowOcclusionDetectionEnabled") }
win.contentView!.addSubview(web); win.orderFrontRegardless(); win.makeFirstResponder(web)
final class Nav: NSObject, WKNavigationDelegate { var done: (() -> Void)?; func webView(_ w: WKWebView, didFinish n: WKNavigation!) { done?(); done = nil } }
let nav = Nav(); web.navigationDelegate = nav
func out(_ v: Any?) { let d = try! JSONSerialization.data(withJSONObject: ["value": v ?? NSNull()]); FileHandle.standardOutput.write(d + Data([10])) }
var last = NSPoint.zero
func mouse(_ t: NSEvent.EventType, _ x: Double, _ y: Double, _ clicks: Int = 1) {
    let p = NSPoint(x: x, y: Double(web.bounds.height) - y); last = p
    guard let e = NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: win.windowNumber, context: nil, eventNumber: 0, clickCount: clicks, pressure: t == .leftMouseUp || t == .mouseMoved ? 0 : 1) else { return }
    switch t { case .leftMouseDown: web.mouseDown(with: e); case .leftMouseUp: web.mouseUp(with: e); case .leftMouseDragged: web.mouseDragged(with: e); default: web.mouseMoved(with: e) }
}
final class P: NSObject { @objc func ended(_ o: NSPrintOperation, success: Bool, contextInfo: UnsafeMutableRawPointer?) { out((try? Data(contentsOf: pdf))?.base64EncodedString() ?? "") } }
let pdf = URL(fileURLWithPath: CommandLine.arguments[1]), pr = P()
@MainActor func act(_ q: [String: Any]) async {
    switch q["do"] as? String ?? "" {
    case "url": await withCheckedContinuation { c in nav.done = { c.resume() }; web.load(URLRequest(url: URL(string: q["url"] as! String)!)) }; out(nil)
    case "js":
        do { out(try await web.callAsyncJavaScript("return (function(){" + (q["script"] as! String) + "}).apply(null,a)", arguments: ["a": q["args"] ?? []], contentWorld: .page)) } catch { out("ERROR " + String(describing: error).prefix(200)) }
    case "shot":
        let c = WKSnapshotConfiguration(); let i = try? await web.takeSnapshot(configuration: c)
        out(i.flatMap { $0.tiffRepresentation }.flatMap { NSBitmapImageRep(data: $0) }.flatMap { $0.representation(using: .png, properties: [:]) }?.base64EncodedString() ?? "")
    case "size": win.setFrame(NSRect(x: -9000, y: 100, width: q["w"] as! Double, height: q["h"] as! Double), display: true); try? await Task.sleep(nanoseconds: 300_000_000); out("\(web.bounds.size)")
    case "zoom": web.pageZoom = q["k"] as! Double; out(nil)
    case "text": web.perform(NSSelectorFromString("insertText:"), with: q["text"] as! String); try? await Task.sleep(nanoseconds: 200_000_000); out(nil)
    case "mouse":
        var down = false, x = Double(last.x), y = Double(web.bounds.height) - Double(last.y), n = 1, upAt = 0.0
        for a in q["acts"] as? [[String: Any]] ?? [] {
            let ms = (a["duration"] as? NSNumber)?.doubleValue ?? 0
            switch a["type"] as! String {
            case "pointerMove":
                let x2 = (a["x"] as! NSNumber).doubleValue, y2 = (a["y"] as! NSNumber).doubleValue, k = max(1, Int(ms / 12))
                for i in 1...k { let f = Double(i) / Double(k); mouse(down ? .leftMouseDragged : .mouseMoved, x + (x2 - x) * f, y + (y2 - y) * f); if ms > 0 { try? await Task.sleep(nanoseconds: 12_000_000) } }; x = x2; y = y2
            case "pointerDown": n = ProcessInfo.processInfo.systemUptime - upAt < 0.35 ? n + 1 : 1; down = true; mouse(.leftMouseDown, x, y, n)
            case "pointerUp": down = false; mouse(.leftMouseUp, x, y, n); upAt = ProcessInfo.processInfo.systemUptime
            default: try? await Task.sleep(nanoseconds: UInt64(ms * 1_000_000))
            }
        }
        out(nil)
    case "print":
        try? FileManager.default.removeItem(at: pdf)
        let i = NSPrintInfo(); i.jobDisposition = .save; i.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = pdf; i.paperSize = NSSize(width: 612, height: 792); i.topMargin = 36; i.bottomMargin = 36; i.leftMargin = 36; i.rightMargin = 36; i.horizontalPagination = .fit
        let o = web.printOperation(with: i); o.showsPrintPanel = false; o.showsProgressPanel = false; o.view?.frame = web.bounds
        o.runModal(for: win, delegate: pr, didRun: #selector(P.ended(_:success:contextInfo:)), contextInfo: nil)
    default: out("unknown")
    }
}
DispatchQueue.global().async { while let l = readLine() { if let q = (try? JSONSerialization.jsonObject(with: Data(l.utf8))) as? [String: Any] { DispatchQueue.main.async { Task { @MainActor in await act(q) } } } }; exit(0) }
app.run()
