// hand19.swift: a mouse and keys on the screen of GitHub's own Mac, one order a line, "ok" after each.
// m X Y | go MS X Y (glide there, button up or down) | d [clicks] | u [clicks] | rd | ru | w MS | key CODE [cmd] [shift] | kd CODE | ku CODE | wheel DX DY N | run COMMAND (does not wait) | at
import AppKit; import CoreGraphics; import Foundation
setvbuf(stdout, nil, _IOLBF, 0)
let src = CGEventSource(stateID: .hidSystemState); var p = CGPoint(x: 5, y: 300), down = false, clicks: Int64 = 1
func post(_ t: CGEventType, _ q: CGPoint, _ b: CGMouseButton = .left) {
    guard let e = CGEvent(mouseEventSource: src, mouseType: t, mouseCursorPosition: q, mouseButton: b) else { return }
    e.setIntegerValueField(.mouseEventDeltaX, value: Int64((q.x - p.x).rounded())); e.setIntegerValueField(.mouseEventDeltaY, value: Int64((q.y - p.y).rounded()))
    if t != .mouseMoved { e.setIntegerValueField(.mouseEventClickState, value: clicks); if t == .leftMouseDown || t == .leftMouseDragged { e.setDoubleValueField(.mouseEventPressure, value: 1) } }
    e.post(tap: .cghidEventTap); p = q
}
func now() -> Double { ProcessInfo.processInfo.systemUptime }
while let l = readLine() {
    let a = l.split(separator: " ").map(String.init); if a.isEmpty { continue }; let n = a.dropFirst().compactMap { Double($0) }
    switch a[0] {
    case "m": post(down ? .leftMouseDragged : .mouseMoved, CGPoint(x: n[0], y: n[1]))
    case "go":
        let s = p, t0 = now(), T = max(n[0], 1) / 1000; var k = 0.0
        while k < 1 { k = min(1, (now() - t0) / T); let e = k * k * (3 - 2 * k); post(down ? .leftMouseDragged : .mouseMoved, CGPoint(x: (s.x + (n[1] - s.x) * e).rounded(), y: (s.y + (n[2] - s.y) * e).rounded())); if k < 1 { usleep(8000) } }
    case "d": clicks = Int64(n.first ?? 1); down = true; post(.leftMouseDown, p)
    case "u": clicks = Int64(n.first ?? 1); post(.leftMouseUp, p); down = false
    case "rd": post(.rightMouseDown, p, .right)
    case "ru": post(.rightMouseUp, p, .right)
    case "w": usleep(UInt32(n[0] * 1000))
    case "key", "kd", "ku":
        var f: CGEventFlags = []; if a.contains("cmd") { f.insert(.maskCommand) }; if a.contains("shift") { f.insert(.maskShift) }; if a.contains("alt") { f.insert(.maskAlternate) }; if a.contains("ctrl") { f.insert(.maskControl) }
        for on in (a[0] == "key" ? [true, false] : [a[0] == "kd"]) { let e = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(n[0]), keyDown: on); if !f.isEmpty { e?.flags = f }; e?.post(tap: .cghidEventTap); usleep(12000) }
    case "wheel": for _ in 0..<Int(n[2]) { CGEvent(scrollWheelEvent2Source: src, units: .pixel, wheelCount: 2, wheel1: Int32(n[1]), wheel2: Int32(n[0]), wheel3: 0)?.post(tap: .cghidEventTap); usleep(12000) }
    case "run": let q = Process(); q.executableURL = URL(fileURLWithPath: "/bin/sh"); q.arguments = ["-c", l.dropFirst(4).description]; q.standardOutput = FileHandle.nullDevice; q.standardError = FileHandle.nullDevice; try? q.run()
    case "at": let q = CGEvent(source: nil)!.location; print("at \(q.x) \(q.y)"); continue
    default: print("?"); continue
    }
    print("ok")
}
