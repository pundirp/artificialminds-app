import XCTest
@testable import AMCore

/// Step 6, F3 on the iPads: a cut that begins while the app runs. Every request the app makes goes through one client;
/// its first failure for want of a connection says "no answer" (the offline line), and the first answer of the site
/// says it is back.
final class SiteSignalTests: XCTestCase {
    private let page = HTTPRequest(url: URL(string: "https://artificial-minds.org/why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html")!)
    private let picture = HTTPRequest(url: URL(string: "https://artificial-minds.org/stillpoint/img/a-1200.webp")!)

    /// A client whose answer is set by the test: the site there, then cut, then back.
    private final class Switchable: HTTPClient, @unchecked Sendable {
        var cut = false
        func send(_ request: HTTPRequest) async throws -> HTTPResponse {
            if cut { throw NetError.offline }
            let type = MIME.type(for: request.url)
            return HTTPResponse(status: 200, headers: ["Content-Type": type], body: Data("x".utf8))
        }
    }

    private final class Signals: @unchecked Sendable {
        private let lock = NSLock()
        private var list: [SiteSignal] = []
        func add(_ s: SiteSignal) { lock.lock(); list.append(s); lock.unlock() }
        var all: [SiteSignal] { lock.lock(); defer { lock.unlock() }; return list }
    }

    func testACutMidSessionIsToldByTheFirstFailureAndItsEndByTheFirstAnswer() async {
        let net = Switchable()
        let signals = Signals()
        let client = ReportingHTTPClient(inner: net, report: { signals.add($0) })
        var link = Connectivity()
        func feed() { for s in signals.all { if s == .noAnswer { link.siteDidNotAnswer() } else { link.siteAnswered() } } }

        _ = try? await client.send(page)
        feed()
        XCTAssertTrue(link.online, "the site answers: online")

        net.cut = true
        let before = signals.all.count
        _ = try? await client.send(picture)
        XCTAssertEqual(Array(signals.all.dropFirst(before)), [.noAnswer], "the first failed request says so")
        feed()
        XCTAssertFalse(link.online, "the offline line is due after the first failed request")
        // The system's path never changed during the cut: a repeated "path up" leaves the line (step 4, F3).
        link.path(true)
        XCTAssertFalse(link.online)

        net.cut = false
        _ = try? await client.send(picture)
        XCTAssertEqual(signals.all.last, .answered)
        link = Connectivity(); feed()
        XCTAssertTrue(link.online, "the first answer after the cut takes the line away")
    }

    func testTheOutcomeIsGivenBackUnchanged() async throws {
        let net = Switchable()
        let client = ReportingHTTPClient(inner: net, report: { _ in })
        let r = try await client.send(page)
        XCTAssertEqual(r.status, 200)
        net.cut = true
        do { _ = try await client.send(page); XCTFail("the failure goes through") } catch { XCTAssertEqual(error as? NetError, .offline) }
    }

    func testWhatCountsAsAnAnswer() {
        XCTAssertEqual(SiteSignal.of(page, .failure(NetError.offline)), .noAnswer)
        XCTAssertEqual(SiteSignal.of(page, .failure(NetError.timeout)), .noAnswer)
        XCTAssertNil(SiteSignal.of(page, .failure(NetError.status(404))), "a missing file is no news of the connection")
        XCTAssertNil(SiteSignal.of(page, .failure(NetError.other("bad data"))))
        XCTAssertEqual(SiteSignal.of(page, .success(HTTPResponse(status: 200, headers: ["Content-Type": "text/html; charset=utf-8"]))), .answered)
        XCTAssertEqual(SiteSignal.of(picture, .success(HTTPResponse(status: 200, headers: ["Content-Type": "image/webp"]))), .answered)
        XCTAssertEqual(SiteSignal.of(picture, .success(HTTPResponse(status: 404))), .answered, "the site said no: it is there")
        XCTAssertNil(SiteSignal.of(picture, .success(HTTPResponse(status: 200, headers: ["Content-Type": "text/html"]))),
                     "a login page in place of a picture (a captive portal) is not the site")
        XCTAssertNil(SiteSignal.of(page, .success(HTTPResponse(status: 503))))
    }
}
