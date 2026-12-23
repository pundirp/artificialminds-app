import XCTest

/// Temporary (walk3-1223-h10). Never merged.
final class Diag10Tests: FingerCase {
    func testPinches() {
        launch(.fresh, [Self.namedPictures])
        goTo("Gallery")
        tap(any("gallery-today"), "today's picture")
        appears(any("viewer-title"), "the picture's name")
        func pic() -> XCUIElement {
            app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).allElementsBoundByIndex
                .first { abs($0.frame.midX - window.midX) < window.width / 2 && $0.frame.width > 20 } ?? any("viewer-title")
        }
        for round in ["today", "next"] {
            if round == "next" { swipe(toNext: true, across: atRest(pic())); sleep(1) }
            let whole = atRest(pic())
            say("\(round): picture \(pic().identifier) \(whole), all \(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).allElementsBoundByIndex.map(\.frame))")
            for (scale, speed) in [(2.0, 2.0), (2.5, 2.0), (4.0, 2.0), (6.0, 2.0), (2.5, 6.0)] {
                pic().pinch(withScale: scale, velocity: speed)
                sleep(1)
                say("\(round): tool pinch \(scale) at \(speed): \(atRest(pic()).width / whole.width)")
                if atRest(pic()).width > whole.width * 1.05 { pic().doubleTap(); sleep(1) }
                say("\(round): back to \(atRest(pic()).width / whole.width)")
            }
            for (from, to, seconds) in [(40.0, 100.0, 0.4), (40.0, 100.0, 1.2), (60.0, 160.0, 0.25), (30.0, 50.0, 0.5)] {
                let n: [NSNumber] = [NSNumber(value: Double(whole.midX)), NSNumber(value: Double(whole.midY)), NSNumber(value: from), NSNumber(value: to), NSNumber(value: seconds)]
                (NSClassFromString("Diag10Touch") as AnyObject).perform(NSSelectorFromString("spread:"), with: n)
                sleep(1)
                say("\(round): two fingers \(from) to \(to) in \(seconds): \(atRest(pic()).width / whole.width)")
                if atRest(pic()).width > whole.width * 1.05 { pic().doubleTap(); sleep(1) }
                say("\(round): back to \(atRest(pic()).width / whole.width)")
            }
        }
    }
}
