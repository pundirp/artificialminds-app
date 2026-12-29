import XCTest

/// Scratch, never merge.
final class ProbeTests: FingerCase {
    func testTurn() {
        ToolWaits.off()
        for how in ["OLDTURN", "NEWTURN"] {
            launch(.fresh, ["-uiTestingForce", "SLOWJUGGLE,SLOWCOVERS," + how])
            let logo = app.buttons["bar-title"].firstMatch
            let f = atRest(logo)
            tap(at: CGPoint(x: f.midX, y: f.midY))
            usleep(700_000)
            let film = watching(after: 3.5) { XCUIDevice.shared.orientation = .landscapeLeft }
            say("PROBE \(how) film \(film.count)")
            let step = max(1, film.count / 24), some = stride(from: 0, to: film.count, by: step).map { film[$0] }
            let r = UIGraphicsImageRendererFormat(); r.scale = 1
            let k: CGFloat = isPad ? 0.6 : 1.6, wide = some.map { $0.size.width * k + 4 }.reduce(0, +), high = some.map { $0.size.height * k }.max() ?? 1
            let all = UIGraphicsImageRenderer(size: CGSize(width: wide, height: high), format: r).image { _ in
                var x: CGFloat = 0
                for s in some { s.draw(in: CGRect(x: x, y: 0, width: s.size.width * k, height: s.size.height * k)); x += s.size.width * k + 4 }
            }
            let a = XCTAttachment(image: all, quality: .medium); a.name = how; a.lifetime = .keepAlways; add(a)
            sleep(2); XCUIDevice.shared.orientation = .portrait; sleep(3); knownWindow = nil
        }
        XCTFail("the pictures are kept")
    }
}
