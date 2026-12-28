import XCTest

final class StripTests: FingerCase {
    func testTheJuggleInPictures() {
        ToolWaits.off()
        for (size, moments) in [("L", [0, 60, 110, 170, 210, 300, 390, 480, 540, 580, 620, 700, 780]), ("AccessibilityXXXL", [0, 210, 300, 390, 480])] {
            for m in moments {
                launch(.fresh, ["-uiTestingForce", "STRIP", "-uiTestingJuggleAt", "\(m)"], textSize: size)
                let logo = app.buttons["bar-title"].firstMatch, f = atRest(logo)
                logo.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)).tap()
                usleep(1_500_000)
                guard let cg = XCUIScreen.main.screenshot().image.cgImage else { continue }
                let z = CGFloat(cg.width) / window.width, r = size == "L" ? CGRect(x: f.minX - 10, y: f.midY - 26, width: f.width + 20, height: 40)
                    : CGRect(x: 0, y: 0, width: min(window.width, 420), height: f.maxY + 4)
                guard let cut = cg.cropping(to: CGRect(x: r.minX * z, y: r.minY * z, width: r.width * z, height: r.height * z)) else { continue }
                let a = XCTAttachment(image: UIImage(cgImage: cut)); a.name = "\(size)-\(m)"; a.lifetime = .keepAlways; add(a)
                say("strip \(size) \(m): the name at \(f) in \(window.size)")
            }
        }
        XCTFail("the pictures are kept")
    }
}
