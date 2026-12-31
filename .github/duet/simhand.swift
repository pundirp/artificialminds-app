// simhand.swift: on GitHub's own rented Mac alone. Presses the mouse in the Simulator's window, as a person does there: no test tool is in it.
// simhand NAME X Y MS WIDE HIGH: X, Y, WIDE, HIGH in points of the phone. Prints the windows it saw and where it pressed.
import AppKit; import CoreGraphics
let a = CommandLine.arguments, x = Double(a[2])!, y = Double(a[3])!, ms = Double(a[4])!, W = Double(a[5])!, H = Double(a[6])!
let all = (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]) ?? []
var best: CGRect?, said = ""
for w in all where (w[kCGWindowOwnerName as String] as? String) == "Simulator" && (w[kCGWindowLayer as String] as? Int) == 0 {
    guard let d = w[kCGWindowBounds as String] as? NSDictionary, let b = CGRect(dictionaryRepresentation: d) else { continue }
    let n = (w[kCGWindowName as String] as? String) ?? "?"; said += "[\(Int(b.minX)),\(Int(b.minY)) \(Int(b.width))x\(Int(b.height)) \(n.contains(a[1]) ? "MINE" : n == "?" ? "?" : "other")] "
    if b.width > 120 && b.height > 200 && (n.contains(a[1]) || best == nil) { best = b }
}
guard let b = best else { print("no window \(said)"); exit(1) }
// the phone's screen fills the window's width; what is left at the top is the title bar
let k = b.width / W, bar = b.height - H * k, p = CGPoint(x: b.minX + x * k, y: b.minY + bar + y * k)
if x >= 0 {
    let s = CGEventSource(stateID: .hidSystemState)
    for t in [CGEventType.mouseMoved, .leftMouseDown, .leftMouseUp] {
        let e = CGEvent(mouseEventSource: s, mouseType: t, mouseCursorPosition: p, mouseButton: .left)
        if t != .mouseMoved { e?.setIntegerValueField(.mouseEventClickState, value: 1) }
        e?.post(tap: .cghidEventTap); usleep(t == .leftMouseDown ? UInt32(ms * 1000) : 60000)
    }
}
print("pressed at \(Int(p.x)),\(Int(p.y)) scale \(String(format: "%.3f", k)) bar \(Int(bar)) \(said)")
