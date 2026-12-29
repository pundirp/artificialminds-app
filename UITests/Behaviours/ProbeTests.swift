import XCTest

/// Scratch, never merge.
final class ProbeTests: FingerCase {
    private func start(_ name: String, at seconds: String = "14") throws -> MadeUpSite {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT"))
        site.serve("a"); site.holdItsList(for: 0)
        launch(.fresh, ["-uiTestingSiteAt", "\(site.port)", "-uiTestingAskAgainAt", seconds, Self.namedPictures])
        goTo(name)
        drag(-0.6 * readable.height); drag(-0.6 * readable.height)
        settledLook(readable)
        return site
    }

    /// Whether a row jumps for a picture or two as the list comes in.
    func testFilm() throws {
        for name in ["Latest", "Home"] {
            let site = try start(name), asked = site.timesAsked("/app.json"), first = look(readable.insetBy(dx: 0, dy: 30)), part = readable.insetBy(dx: 0, dy: 30)
            site.serve("b")
            var seen: [String] = [], came: Date?
            let stop = Date().addingTimeInterval(20)
            while Date() < stop, came.map({ Date().timeIntervalSince($0) < 3 }) ?? true {
                seen.append(String(format: "%.3f", look(part).differs(from: first)))
                if came == nil, seen.count % 4 == 0, site.timesAsked("/app.json") > asked { came = Date(); seen.append("came") }
            }
            say("FILM \(name): \(seen)")
        }
    }

    /// A finger rests on the list, after a drag, as the list comes in.
    func testFinger() throws {
        let site = try start("Latest", at: "20"), row = app.buttons["latest-11"].firstMatch
        site.serve("b")
        let asked = site.timesAsked("/app.json")
        func stands() -> [String] { everything().filter { $0.id.hasPrefix("latest-") && readable.contains($0.middle) }.sorted { $0.frame.minY < $1.frame.minY }.map { "\($0.id) \(Int($0.frame.minY))" } }
        say("FINGER before \(stands())")
        let film = watching(after: 0.2) { drag(-60, from: CGPoint(x: readable.midX, y: readable.midY), hold: 16) }
        say("FINGER asked \(site.timesAsked("/app.json") - asked) film \(film.count) lifted: \(stands()) has the new one \(row.exists)")
        let part = readable.insetBy(dx: 0, dy: 30)
        let held = film.suffix(max(1, film.count * 9 / 10))
        if let a = held.first { say("FINGER under it: \(held.enumerated().filter { $0.offset % max(1, held.count / 20) == 0 }.map { String(format: "%.3f", look(part, in: $0.element).differs(from: look(part, in: a))) })") }
        sleep(2)
        say("FINGER later \(stands()) has the new one \(row.exists)")
    }

    /// A picture is open as the list comes in, and then as the device turns there and back.
    func testPicture() throws {
        let site = try start("Gallery", at: "25"), asked = site.timesAsked("/app.json")
        guard let (tile, _, _) = openAPicture() else { return }
        site.serve("b")
        until("asked", within: 30) { site.timesAsked("/app.json") > asked }
        sleep(2)
        say("PICTURE \(tile.label) and then \(pictureName), \(pictureCount.label)")
        closeThePicture()
        let b = app.buttons[tile.id].firstMatch
        say("PICTURE its thumbnail stood at \(tile.frame) and stands at \(b.frame), in reach \(isInReach(b))")
        guard let (two, _, _) = openAPicture() else { return }
        turn(.landscapeLeft); turn(.portrait)
        closeThePicture()
        let c = app.buttons[two.id].firstMatch
        settledLook(readable)
        say("PICTURE turned there and back: \(two.frame) and \(c.frame), in reach \(isInReach(c))")
    }
}
