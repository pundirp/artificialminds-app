import XCTest

/// Scratch, never merge: no connection, then a hotel's sign-in page for every address, then the site.
final class TryM29Tests: FingerCase {
    func testAHotelsSignIn() throws {
        continueAfterFailure = true
        let s = try MadeUpSite(port: madeUpSite("AM_SITE_PORT")), line = app.staticTexts["offline-line"].firstMatch
        for pulls in [true, false] {
            s.holdItsList(for: 0); s.serve("b"); s.signIn(true)
            launch(.keeping, ["-uiTestingSiteAt", "\(s.port)", "-uiTestingCutAt", "0", "-uiTestingCutFor", "8"], environment: ["AM_SITE_TEST_ID": UUID().uuidString])
            sleep(10)
            say("HOTEL pulls \(pulls): the line that there is no connection: \(line.exists)")
            if pulls {
                let n = s.timesAsked("/app.json")
                tap(tab("Home"), "the Home tab once more"); settledLook(readable)
                drag(0.75 * readable.height, speed: 400, hold: 0.6)
                until("the pull asks for the list, and gets the sign-in page", within: 12) { s.timesAsked("/app.json") > n }
                sleep(2)
            }
            s.signIn(false)
            goTo("Latest")
            let new = app.buttons["latest-11"].firstMatch, before = s.timesAsked("/app.json")
            var diary: [String] = [], there = false
            for k in 1...18 {
                sleep(5)
                there = new.exists
                diary.append("\(k * 5):\(line.exists ? "off" : "on")\(there ? "+" : "") \(s.timesAsked("/app.json") - before)")
                if there { break }
            }
            say("HOTEL pulls \(pulls), signed in: \(diary)")
            if !there {
                leaveAndReturn(); sleep(8)
                say("HOTEL pulls \(pulls), after another app: the new list \(new.exists), asked \(s.timesAsked("/app.json") - before)")
            }
            XCTAssertTrue(there, "pulls \(pulls): the new list comes by itself once the reader has signed in")
        }
    }
}
