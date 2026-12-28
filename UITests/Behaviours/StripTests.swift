import XCTest

final class StripTests: FingerCase {
    func testThePressInPictures() {
        ToolWaits.off()
        for (what, more) in [("press", ["-uiTestingForce", "STRIP"]), ("still", ["-uiTestingForce", "STRIP", "-uiTestingReduceMotion"]), ("juggle", ["-uiTestingForce", "STRIP", "-uiTestingJuggleAt", "300"])] {
            launch(.fresh, more)
            let logo = app.buttons["bar-title"].firstMatch, f = atRest(logo)
            if what == "juggle" { logo.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)).tap(); usleep(900_000) }
            func keep(_ shot: UIImage, _ name: String) {
                guard let cg = shot.cgImage else { return }
                let z = CGFloat(cg.width) / window.width, r = CGRect(x: f.minX - 10, y: f.midY - 26, width: f.width + 20, height: 40)
                guard let cut = cg.cropping(to: CGRect(x: r.minX * z, y: r.minY * z, width: r.width * z, height: r.height * z)) else { return }
                let a = XCTAttachment(image: UIImage(cgImage: cut)); a.name = name; a.lifetime = .keepAlways; add(a)
            }
            keep(XCUIScreen.main.screenshot().image, "\(what)-before")
            let film = watching { drag(200, from: CGPoint(x: f.midX, y: f.midY), rest: 4) }
            say("\(what): \(film.count) pictures")
            if film.count > 3 { keep(film[film.count / 2], "\(what)-held") }
            sleep(1)
            keep(XCUIScreen.main.screenshot().image, "\(what)-after")
        }
        XCTFail("the pictures are kept")
    }
}
