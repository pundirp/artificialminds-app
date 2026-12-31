import XCTest

/// Scratch. A card low in Home's list is opened and the logo is pressed so soon after.
final class FightTests: FingerCase {
    private func fight(_ kind: String, _ essays: [Essay], _ delays: [Double], _ arguments: [String] = []) {
        continueAfterFailure = true
        var bad = 0
        for (n, delay) in delays.enumerated() {
            let essay = essays[n % essays.count], hook = kind == "hook"
            if hook || n == 0 { launch(.fresh, arguments, environment: hook ? ["AM_FIGHT": "\(Int(delay * 1000))"] : [:]) }
            ToolWaits.off()
            let top = any("band-1"), stood = atRest(top), logo = atRest(app.buttons["bar-title"].firstMatch)
            let card = card(essay), f = bring(card, "the card of \(essay.title)")
            usleep(500_000)
            let began = Date()
            tap(at: CGPoint(x: f.midX, y: f.midY))
            let lifted = Date().timeIntervalSince(began)
            if !hook {
                usleep(UInt32(delay * 1_000_000))
                tap(at: CGPoint(x: logo.midX, y: logo.midY))
            }
            let pressed = Date().timeIntervalSince(began)
            usleep(3_000_000)
            let now = top.exists ? top.frame : .null, open = any("open-card-read").exists, reach = isInReach(top)
            let ok = reach && !open && abs(now.minY - stood.minY) < 2
            if !ok {
                bad += 1
                if let out = ProcessInfo.processInfo.environment["M46_OUT"] {
                    try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(out)/\(kind)-\(arguments.isEmpty ? "" : "still-")\(Int(delay * 1000)).png"))
                }
            }
            say("FIGHT \(kind) \(arguments.isEmpty ? "" : "still ")\(essay) \(String(format: "%.2f", delay)): \(ok ? "ok" : "BAD"), first card \(stood.minY) then \(now.minY), in reach \(reach), a card open \(open), card back after \(String(format: "%.2f", lifted)), logo back after \(String(format: "%.2f", pressed))")
            if !ok { launch(.fresh, arguments, environment: hook ? ["AM_FIGHT": "\(Int(delay * 1000))"] : [:]) }
        }
        say("FIGHT \(kind) \(arguments): \(bad) of \(delays.count) bad")
    }

    func testFinger1() { fight("finger", [.attention], stride(from: 0.0, through: 0.9, by: 0.1).map { $0 }) }
    func testFinger2() { fight("finger", [.attention, .searchMe], stride(from: 0.05, through: 0.95, by: 0.1).map { $0 }) }
    func testHook1() { fight("hook", [.attention], [0, 0.03, 0.05, 0.06, 0.1, 0.2, 0.3, 0.4]) }
    func testHook2() { fight("hook", [.attention], [0.5, 0.6, 0.65, 0.7, 0.72, 0.75, 0.8, 0.9]) }
    func testStill() { fight("finger", [.attention], stride(from: 0.0, through: 0.9, by: 0.1).map { $0 }, ["-uiTestingReduceMotion"]) }
}
