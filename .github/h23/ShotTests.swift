import XCTest

final class ShotTests: FingerCase {
    private func twice(_ what: String, _ more: [String], wait: UInt32) {
        launch(.fresh, [Self.namedPictures] + more)
        guard let (_, picture, frame) = openAPicture() else { return }
        sleep(wait)
        say("DIAG \(what): before \(frame) hittable \(picture.isHittable)")
        tapTwice(picture, "the picture")
        for _ in 0..<14 { usleep(250_000); say("DIAG \(what): \(picture.frame)") }
    }
    func testA() { twice("plain", [], wait: 1) }
    func testB() { twice("slow, after the flight", ["-uiTestingForce", "SLOWPICTURES"], wait: 5) }
    func testC() { twice("slow, at once", ["-uiTestingForce", "SLOWPICTURES"], wait: 0) }
    func testD() {
        launch(.fresh, [Self.namedPictures])
        guard let (_, picture, frame) = openAPicture() else { return }
        for d in [40, 80, 120] {
            let p = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY - CGFloat(d)))
            p.tap(); p.tap(); sleep(1); say("DIAG two single taps: \(picture.frame)")
        }
    }
}
