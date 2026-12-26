import XCTest

final class ShotTests: FingerCase {
    private func twice(_ what: String, _ more: [String], wait: UInt32) {
        launch(.fresh, [Self.namedPictures] + more)
        guard let (_, picture, frame) = openAPicture() else { return }
        sleep(wait)
        say("DIAG \(what): before \(frame) hittable \(picture.isHittable)")
        tapTwice(picture, "the picture")
        for _ in 0..<4 { usleep(900_000); say("DIAG \(what): \(picture.frame)") }
    }
    func testA() { twice("0.02", ["-uiTestingForce", "SLOWPICTURES"], wait: 0) }
}
