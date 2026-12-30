// ax.swift list | press WORDS | up WORDS | down WORDS | focus WORDS: Safari's front page by the accessibility interface alone, as VoiceOver uses it
import AppKit
import ApplicationServices
let a = CommandLine.arguments, verb = a[1], want = a.count > 2 ? a[2] : "", nth = a.count > 3 ? Int(a[3])! : 0
print("trusted \(AXIsProcessTrusted())")
guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Safari").first else { print("no Safari"); exit(1) }
let root = AXUIElementCreateApplication(app.processIdentifier)
AXUIElementSetAttributeValue(root, "AXEnhancedUserInterface" as CFString, true as CFTypeRef)
func get(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success ? v : nil }
func str(_ e: AXUIElement, _ k: String) -> String { if let s = get(e, k) as? String { return s }; if let n = get(e, k) as? NSNumber { return n.stringValue }; return "" }
func kids(_ e: AXUIElement) -> [AXUIElement] { (get(e, "AXChildren") as? [AXUIElement]) ?? [] }
var web: AXUIElement?
func seek(_ e: AXUIElement, _ d: Int) { if web != nil || d > 14 { return }; if str(e, "AXRole") == "AXWebArea" { web = e; return }; for c in kids(e) { seek(c, d + 1) } }
if let w = get(root, "AXFocusedWindow") ?? get(root, "AXMainWindow") { seek(w as! AXUIElement, 0) }
if web == nil { seek(root, 0) }
guard let page = web else { print("no page"); exit(1) }
var all: [(AXUIElement, String, String)] = []
func name(_ e: AXUIElement) -> String { for k in ["AXTitle", "AXDescription", "AXValue"] { let t = str(e, k); if !t.isEmpty { return t } }; return "" }
func go(_ e: AXUIElement, _ d: Int) {
    let r = str(e, "AXRole"); all.append((e, r, name(e)))
    if ["AXButton", "AXLink"].contains(r) && !name(e).isEmpty { return }
    if d < 60 { kids(e).forEach { go($0, d + 1) } }
}
go(page, 0)
if verb == "list" {
    for (e, r, n) in all where !n.isEmpty && r != "AXWebArea" && r != "AXScrollBar" { let v = str(e, "AXValueDescription"), h = str(e, "AXHelp"), on = (get(e, "AXEnabled") as? Bool) ?? true; print("  \(r.dropFirst(2)) '\(n.prefix(190))'\(v.isEmpty ? "" : " says '\(v)'")\(h.isEmpty ? "" : " help '\(h.prefix(80))'")\(on ? "" : " OFF")") }
    exit(0)
}
let hits = all.filter { ["AXButton", "AXLink", "AXSlider", "AXTextArea", "AXTextField"].contains($0.1) && $0.2.localizedCaseInsensitiveContains(want) }
guard hits.count > nth else { print("NOT FOUND \(want)"); exit(1) }
let e = hits[nth].0
var acts: CFArray?; AXUIElementCopyActionNames(e, &acts)
let act = ["press": "AXPress", "up": "AXIncrement", "down": "AXDecrement"][verb]
let r = act != nil ? AXUIElementPerformAction(e, act! as CFString) : AXUIElementSetAttributeValue(e, "AXFocused" as CFString, true as CFTypeRef)
print("\(verb) '\(hits[nth].2.prefix(60))': \(r == .success ? "done" : "error \(r.rawValue)"), it offers \((acts as? [String]) ?? []), now '\(str(e, "AXValueDescription"))' \(str(e, "AXValue").prefix(60))")
