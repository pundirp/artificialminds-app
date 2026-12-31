// wheel.swift X Y DY TIMES: turns a mouse's wheel over a point of the screen of GitHub's own Mac
import CoreGraphics; import Foundation
let a = CommandLine.arguments.dropFirst().compactMap { Double($0) }
CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: CGPoint(x: a[0], y: a[1]), mouseButton: .left)?.post(tap: .cghidEventTap); usleep(80_000)
for _ in 0..<Int(a[3]) { CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: Int32(a[2]), wheel2: 0, wheel3: 0)?.post(tap: .cghidEventTap); usleep(16_000) }
