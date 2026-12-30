import XCTest

// Scratch, never merge: Where the Light Begins on the iPad mini, black under Fish and red under Dog. The page fits its window, so it moves up
// only while a finger holds it. The pictures are taken from outside, with the finger still on the page.
final class StoreLight: FingerCase {
    override func setUp() { super.setUp(); continueAfterFailure = true }
    /// While the file named in AM_MARK holds a name, the workflow photographs the simulator from outside, once after the other.
    private func mark(_ name: String?) {
        guard let p = ProcessInfo.processInfo.environment["AM_MARK"] else { return XCTFail("no place for the mark") }
        if let name { try? name.write(toFile: p, atomically: true, encoding: .utf8) } else { try? FileManager.default.removeItem(atPath: p) }
    }
    private func take(_ name: String, _ step: Double, _ pulls: [CGFloat]) {
        launch(step: step, environment: ["AM_PROBE": Self.experiment])
        openExperiment("where-the-light-begins")
        carry("black", to: 5); carry("red", to: 3); usleep(900_000)
        mark("\(name)-rest"); sleep(3); mark(nil)
        let w = window, from = CGPoint(x: w.minX + w.width * 0.88, y: w.minY + w.height * 0.74)
        for p in pulls {
            mark("\(name)-pull\(Int(p))"); move(from: from, to: CGPoint(x: from.x, y: from.y - p), speed: 300, hold: 5); mark(nil)
            usleep(1_500_000)
        }
    }
    func testA120() { take("120", 1.2, [240, 270, 300, 330, 360]) }
    func testB110() { take("110", 1.1, [280, 340, 400]) }
    func testC100() { take("100", 1, [340, 420, 500]) }
}
