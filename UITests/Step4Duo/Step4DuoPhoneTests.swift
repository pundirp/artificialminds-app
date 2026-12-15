import XCTest

/// Step 4 tester "duo": the iPhone 17. Each test is run on its own by the workflow, with its own time limit.
final class Step4DuoPhoneTests: Step4DuoBase {

    /// H5-C13, the other side: the same turns on an iPhone that turns (the app, Safari, Photos, Maps).
    func test01Turning() { turningProof() }

    /// H5-C04, H5-C08, C-03, C-09, R2-C-02.
    func test02Network() { networkChecks("ip", slow: true) }

    /// NEW-canon and NT-canon on the iPhone 17.
    func test03Canon() {
        launch(plainArgs + ["-textStep", "1"])
        canonJourney("ip")
    }

    /// C-01 and R2-C-10: addresses handed to the app, cold and warm.
    func test04Links() { linksCheck("ip") }

    /// R2-a-01, R2-B-01, R2-B-05, A14, B-23, B-14; the viewer (R2-a-06, B-08, R2-C-01, R2-C-08); the reader (R2-C-07,
    /// B-05, R2-C-11, R2-a-12, R2-C-04).
    func test05Specifics() {
        launch(plainArgs + ["-textStep", "1"])
        experimentChecks("ip", names: ["The Mirror Search", "Human or Machine", "The Stitched Movie"])
        viewerChecks("ip")
        readerChecks("ip")
    }

    /// R2-C-06, C-21.
    func test06Relaunch() { relaunchCheck("ip") }

    /// R2-C-03, R2-a-03, A20, A22.
    func test07Keep() { keepCheck("ip") }

    /// R2-a-02, R2-a-04, A21, C-16, B-26, R2-C-09.
    func test08Search() {
        launch(plainArgs + ["-textStep", "1"])
        searchChecks("ip", landings: true)
        settingsLook("ip")
    }

    /// R2-C-12, R2-C-13.
    func test09Widget() { widgetCheck("ip") }

    /// Fresh eyes with the animations running (no -uiTesting).
    func test10Live() { liveJourney("ip-live") }

    /// NEW-counter on the iPhone: the label names "iPhone" (short journey).
    func test11Counter() { counterJourney("ip", full: false) }

    /// NEW-counter: a reload, a page process killed from the Mac, and Try again (reader and experiment).
    func test12CounterMore() { counterMore("ip") }

    /// R2-C-10: the chapter address, cold and warm; the home, search and www addresses.
    func test13Chapter() { chapterCheck("ip") }

    /// R2-C-08 again (run 4 found the sheet up before its Share item was looked for): the viewer's Share, then Copy.
    func test14Viewer() {
        launch(plainArgs + ["-textStep", "1"])
        viewerChecks("ip2")
    }

    /// H5-C13, the iPhone side of the system's own apps: Safari turned (the site cut).
    func test15Safari() {
        host("net-off")
        safari.launch(); sleep(6)
        turnProbe(safari, "safari")
        XCUIDevice.shared.orientation = .portrait
        safari.terminate()
        host("net-on")
    }

    /// H5-C04 control: the first visit with the site reachable.
    func test16FirstOnline() { firstVisitOnline("ip") }

    /// R2-a-01 end line, after the experiment is opened again; B-14 and A14 on the iPhone.
    func test17Experiments() {
        launch(plainArgs + ["-textStep", "1"])
        experimentChecks("ip2", names: ["The Mirror Search", "Where the Light Begins"])
    }
}
