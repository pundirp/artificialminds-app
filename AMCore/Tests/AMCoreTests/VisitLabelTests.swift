import XCTest
@testable import AMCore

/// The app's name on a visit (the owner's task of 14 December 2026): one test for each device case.
final class VisitLabelTests: XCTestCase {
    func testIPhone() {
        let d = VisitLabel.device(onMac: false, padIdiom: false, model: "iPhone18,1")
        XCTAssertEqual(d, .iPhone)
        XCTAssertEqual(VisitLabel.label(device: d, version: "1.0", simulator: false), "Artificial Minds iPhone App 1.0")
        // An unknown model is an iPhone too.
        XCTAssertEqual(VisitLabel.device(onMac: false, padIdiom: false, model: ""), .iPhone)
    }

    func testIPad() {
        let d = VisitLabel.device(onMac: false, padIdiom: true, model: "iPad17,1")
        XCTAssertEqual(d, .iPad)
        XCTAssertEqual(VisitLabel.label(device: d, version: "1.0", simulator: false), "Artificial Minds iPad App 1.0")
    }

    func testMac() {
        // On a Mac the idiom can be the iPad's and the model a Mac's; the Mac wins.
        let d = VisitLabel.device(onMac: true, padIdiom: true, model: "Mac16,1")
        XCTAssertEqual(d, .mac)
        XCTAssertEqual(VisitLabel.label(device: d, version: "1.1", simulator: false), "Artificial Minds Mac App 1.1")
    }

    func testIPhoneDuo() {
        let d = VisitLabel.device(onMac: false, padIdiom: false, model: "iPhone19,4")
        XCTAssertEqual(d, .iPhoneDuo)
        XCTAssertEqual(VisitLabel.label(device: d, version: "1.0", simulator: false), "Artificial Minds iPhone Duo App 1.0")
        // Read from the model, whatever the idiom: the Duo stays the Duo open or closed.
        XCTAssertEqual(VisitLabel.device(onMac: false, padIdiom: true, model: "iPhone19,4"), .iPhoneDuo)
        // Its neighbours are plain iPhones.
        XCTAssertEqual(VisitLabel.device(onMac: false, padIdiom: false, model: "iPhone19,3"), .iPhone)
    }

    func testSimulatorSuffix() {
        XCTAssertEqual(VisitLabel.label(device: .iPad, version: "1.0", simulator: true), "Artificial Minds iPad App 1.0, simulator")
        XCTAssertEqual(VisitLabel.label(device: .iPhone, version: "1.0", simulator: true), "Artificial Minds iPhone App 1.0, simulator")
        XCTAssertEqual(VisitLabel.label(device: .iPhoneDuo, version: "1.0", simulator: true), "Artificial Minds iPhone Duo App 1.0, simulator")
        XCTAssertEqual(VisitLabel.label(device: .mac, version: "1.0", simulator: true), "Artificial Minds Mac App 1.0, simulator")
    }

    func testScriptEncodesTheLabel() {
        XCTAssertEqual(VisitLabel.script(label: "Artificial Minds iPad App 1.0, simulator", counting: true),
                       "window.goatcounter = window.goatcounter || {}; window.goatcounter.referrer = \"Artificial Minds iPad App 1.0, simulator\";")
        // Quotes, a backslash and a line break stay inside the string.
        let s = VisitLabel.script(label: "a\"b\\c\nd</script>", counting: true)
        XCTAssertTrue(s.hasSuffix("window.goatcounter.referrer = \"a\\\"b\\\\c\\nd</script>\";"), s)
    }

    func testScriptWithCountingOff() {
        XCTAssertEqual(VisitLabel.script(label: "Artificial Minds iPhone App 1.0, simulator", counting: false),
                       "window.goatcounter = window.goatcounter || {}; window.goatcounter.referrer = \"Artificial Minds iPhone App 1.0, simulator\"; window.goatcounter.no_onload = true;")
        XCTAssertFalse(VisitLabel.script(label: "x", counting: true).contains("no_onload"))
    }
}
