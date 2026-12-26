import XCTest
@testable import AMCore

final class MessageCheckTests: XCTestCase {
    func testEmail() {
        XCTAssertNil(MessageCheck.email(" name@example.com "))
        XCTAssertEqual(MessageCheck.email(""), "Enter an email address, so Pundir can reply.")
        for bad in ["name", "name@example", "name@@example.com", "na me@example.com", "name@example..com", "@example.com"] {
            XCTAssertNotNil(MessageCheck.email(bad), bad)
        }
    }

    func testPhone() {
        XCTAssertEqual(try MessageCheck.phone("", callingCode: "1").get().e164, "")
        XCTAssertEqual(try MessageCheck.phone("1 555 123 4567", callingCode: "1").get(), .init(e164: "+15551234567", shown: "(555) 123-4567"))
        XCTAssertEqual(try MessageCheck.phone("030 1234567", callingCode: "49").get().e164, "+490301234567")
        guard case .failure(let e) = MessageCheck.phone("555 12", callingCode: "1") else { return XCTFail() }
        XCTAssertEqual(e.line, "A +1 number has ten digits: the area code and the number.")
        guard case .failure(let f) = MessageCheck.phone("+44 20", callingCode: "44") else { return XCTFail() }
        XCTAssertEqual(f.line, "Use digits only. The country code +44 is already added.")
        guard case .failure(let g) = MessageCheck.phone("12", callingCode: "44") else { return XCTFail() }
        XCTAssertEqual(g.line, "This number is too short for +44.")
        // A calling code that is empty or odd never crashes.
        _ = MessageCheck.phone("5551234", callingCode: "")
        _ = MessageCheck.phone("5551234", callingCode: "9999")
    }
}
