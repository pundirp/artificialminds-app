// hand.swift: a mouse on the screen of GitHub's own Mac. move X Y | click X Y | glide X Y X2 Y2
import CoreGraphics; import Foundation
let v = CommandLine.arguments, a = v.dropFirst(2).compactMap { Double($0) }
func m(_ t: CGEventType, _ x: Double, _ y: Double) { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: CGPoint(x: x, y: y), mouseButton: .left)?.post(tap: .cghidEventTap) }
if v[1] == "glide" { for i in 0...25 { let k = Double(i) / 25; m(.mouseMoved, a[0] + (a[2] - a[0]) * k, a[1] + (a[3] - a[1]) * k); usleep(12_000) } }
else { m(.mouseMoved, a[0] - 3, a[1]); usleep(60_000); m(.mouseMoved, a[0], a[1]); usleep(120_000); if v[1] == "click" { m(.leftMouseDown, a[0], a[1]); usleep(60_000); m(.leftMouseUp, a[0], a[1]) } }
