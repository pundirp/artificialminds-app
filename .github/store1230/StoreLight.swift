import XCTest

// Scratch, never merge: Where the Light Begins on the iPad mini, black under Fish and red under Dog. The page fits its window, so it moves up
// only while a finger holds it. The pictures are taken beside the act, with the finger still on the page.
final class StoreLight: FingerCase {
    override func setUp() { super.setUp(); continueAfterFailure = true }
    private func keep(_ i: UIImage, _ name: String) {
        guard let d = i.pngData() else { return }
        let a = XCTAttachment(data: d, uniformTypeIdentifier: "public.png"); a.name = "am__\(name)__"; a.lifetime = .keepAlways; add(a)
    }
    private func take(_ name: String, _ step: Double, _ pulls: [CGFloat]) {
        launch(step: step, environment: ["AM_PROBE": Self.experiment])
        openExperiment("where-the-light-begins")
        carry("black", to: 5); carry("red", to: 3); usleep(900_000)
        keep(XCUIScreen.main.screenshot().image, "\(name)-rest")
        let w = window, from = CGPoint(x: w.minX + w.width * 0.88, y: w.minY + w.height * 0.74)
        for p in pulls {
            let film = watching { move(from: from, to: CGPoint(x: from.x, y: from.y - p), speed: 300, hold: 3) }
            print("store \(name) pull \(p): \(film.count) pictures")
            for (n, i) in film.enumerated() { keep(i, "\(name)-pull\(Int(p))-\(String(format: "%02d", n))") }
            usleep(1_500_000)
        }
        keep(XCUIScreen.main.screenshot().image, "\(name)-after")
    }
    func testA120() { take("120", 1.2, [240, 270, 300, 330, 360]) }
    func testB110() { take("110", 1.1, [280, 340, 400]) }
    func testC100() { take("100", 1, [340, 420, 500]) }
}
