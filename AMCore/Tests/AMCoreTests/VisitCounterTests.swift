import XCTest
@testable import AMCore

/// The counter in the reader (the owner's decision of 14 December 2026, 21:42): what is open to which host in each
/// mode, the script's one address, the count's address, and a count read back from its address.
final class VisitCounterTests: XCTestCase {
    private func flags(test: Bool, _ args: [String] = []) -> BuildFlags {
        BuildFlags(isTestBuild: test, arguments: ["app"] + args, environment: [:])
    }

    func testModes() {
        XCTAssertEqual(VisitCounter.mode(flags(test: false)), BuildFlags.countVisitsOnDevices ? .on : .off,
                       "a device build counts only when the version's line turns counting on (off in version 1)")
        XCTAssertEqual(VisitCounter.mode(flags(test: false, ["-flag.countVisits", "YES"])), .on, "the counting code still reaches mode on")
        XCTAssertEqual(VisitCounter.mode(flags(test: true)), .off, "a simulator build sends nothing")
        XCTAssertEqual(VisitCounter.mode(flags(test: true, ["-flag.countVisits", "YES"])), .dryRun,
                       "counting turned on in a simulator is a dry run unless the dry run is turned off too")
        XCTAssertEqual(VisitCounter.mode(flags(test: true, ["-flag.countVisits", "YES", "-flag.countVisitsDryRun", "NO"])), .on)
        XCTAssertEqual(VisitCounter.mode(flags(test: false, ["-flag.countVisits", "NO"])), .off)
        XCTAssertEqual(VisitCounter.mode(flags(test: false, ["-flag.countVisits", "YES", "-flag.countVisitsDryRun", "YES"])), .dryRun)
        XCTAssertEqual(BuildFlags.Flag.countVisitsDryRun.argumentName, "-flag.countVisitsDryRun")
        XCTAssertEqual(BuildFlags.Flag.countVisitsDryRun.environmentName, "AM_FLAG_COUNT_VISITS_DRY_RUN")
        XCTAssertTrue(BuildFlags(isTestBuild: true).isOn(.countVisitsDryRun))
        XCTAssertFalse(BuildFlags(isTestBuild: false).isOn(.countVisitsDryRun))
    }

    /// The page's tag, resolved against a page under the app's scheme, is the one address the app serves.
    func testTheScriptTagResolvesToTheServedAddress() throws {
        let page = try XCTUnwrap(URL(string: "amsite://artificial-minds.org/about/about.html"))
        let script = try XCTUnwrap(URL(string: "//gc.zgo.at/count.js", relativeTo: page)?.absoluteURL)
        XCTAssertEqual(script.absoluteString, "amsite://gc.zgo.at/count.js")
        XCTAssertTrue(VisitCounter.servesScript(script, mode: .on))
        XCTAssertTrue(VisitCounter.servesScript(script, mode: .dryRun))
        XCTAssertFalse(VisitCounter.servesScript(script, mode: .off))
    }

    func testOnlyTheScriptsOwnAddressIsServed() {
        for s in ["amsite://gc.zgo.at/count.js?x=1", "amsite://gc.zgo.at/count.v4.js", "amsite://gc.zgo.at/", "amsite://gc.zgo.at:8080/count.js",
                  "amsite://evil.gc.zgo.at/count.js", "amsite://gc.zgo.at.evil.com/count.js", "https://gc.zgo.at/count.js",
                  "amsite://user@gc.zgo.at/count.js", "amsite://artificial-minds.org/count.js", "amsite://gc.zgo.at/count.js/x"] {
            XCTAssertFalse(VisitCounter.servesScript(URL(string: s)!, mode: .on), s)
        }
        XCTAssertTrue(VisitCounter.servesScript(URL(string: "AMSITE://GC.ZGO.AT/count.js")!, mode: .on))
    }

    func testCountRequests() {
        XCTAssertTrue(VisitCounter.isCountRequest(URL(string: "https://artificialminds.goatcounter.com/count?p=%2Fabout%2Fabout.html")!))
        for s in ["http://artificialminds.goatcounter.com/count?p=x", "https://artificialminds.goatcounter.com/count",
                  "https://artificialminds.goatcounter.com/api/v0/stats?x=1", "https://other.goatcounter.com/count?p=x",
                  "https://artificialminds.goatcounter.com.evil.com/count?p=x", "amsite://artificialminds.goatcounter.com/count?p=x"] {
            XCTAssertFalse(VisitCounter.isCountRequest(URL(string: s)!), s)
        }
    }

    // MARK: The rule list, applied as WebKit applies it: every rule whose url-filter matches, in order; "block" blocks,
    // "ignore-previous-rules" undoes what came before. url-filter is case-insensitive by default.

    private func blocked(_ url: String, _ mode: VisitCounter.Mode, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard let data = VisitCounter.contentRules(mode).data(using: .utf8),
              let rules = try? JSONSerialization.jsonObject(with: data) as? [[String: [String: String]]] else {
            XCTFail("the rule list is not JSON", file: file, line: line); return true
        }
        var isBlocked = false
        for r in rules {
            guard let f = r["trigger"]?["url-filter"], let a = r["action"]?["type"],
                  let re = try? NSRegularExpression(pattern: f, options: [.caseInsensitive]) else {
                XCTFail("a rule does not read: \(r)", file: file, line: line); continue
            }
            XCTAssertEqual(r["trigger"]?.count, 1, "a trigger holds only its url-filter", file: file, line: line)
            guard re.firstMatch(in: url, range: NSRange(url.startIndex..., in: url)) != nil else { continue }
            if a == "block" { isBlocked = true } else if a == "ignore-previous-rules" { isBlocked = false } else { XCTFail("action \(a)") }
        }
        return isBlocked
    }

    private let script = "amsite://gc.zgo.at/count.js"
    private let count = "https://artificialminds.goatcounter.com/count?p=%2Fabout%2Fabout.html&r=Artificial%20Minds%20iPhone%20App%201.0&s=390&b=0&rnd=abcde"

    func testOffKeepsBothCounterAddressesBlocked() {
        XCTAssertTrue(blocked(script, .off))
        XCTAssertTrue(blocked(count, .off))
        XCTAssertEqual(VisitCounter.ruleListIdentifier(.off), "am-site-only", "the same list as before the decision")
    }

    func testDryRunOpensTheScriptAndKeepsTheCountBlocked() {
        XCTAssertFalse(blocked(script, .dryRun))
        XCTAssertTrue(blocked(count, .dryRun), "a dry run's count is blocked even if the hook failed")
    }

    func testOnOpensExactlyTheScriptAndTheCount() {
        XCTAssertFalse(blocked(script, .on))
        XCTAssertFalse(blocked(count, .on))
        for s in ["https://gc.zgo.at/count.js", "amsite://gc.zgo.at/count.js?v=2", "amsite://gc.zgo.at/other.js",
                  "https://artificialminds.goatcounter.com/count", "https://artificialminds.goatcounter.com/counter?p=x",
                  "https://artificialminds.goatcounter.com/api/v0/export", "https://artificialminds.goatcounter.com/",
                  "https://artificialminds.goatcounter.com.evil.com/count?p=x", "https://evil.com/?https://artificialminds.goatcounter.com/count?p=x",
                  "https://other.goatcounter.com/count?p=x", "https://goatcounter.com/count?p=x", "http://artificialminds.goatcounter.com/count?p=x",
                  "https://example.com/x.js", "https://bsky.app/intent/compose?text=x", "amsite://example.com/x"] {
            XCTAssertTrue(blocked(s, .on), s)
        }
    }

    func testTheSiteStaysOpenInEveryMode() {
        for m in [VisitCounter.Mode.off, .dryRun, .on] {
            for s in ["amsite://artificial-minds.org/about/about.html", "https://artificial-minds.org/x.png",
                      "https://www.artificial-minds.org/", "about:blank", "data:image/png;base64,AA", "blob:amsite://artificial-minds.org/1"] {
                XCTAssertFalse(blocked(s, m), "\(m) \(s)")
            }
            XCTAssertTrue(blocked("https://example.com/", m))
        }
    }

    /// The rule list for "off" is the list the app compiled before the decision, rule for rule.
    func testOffIsTheOldList() throws {
        let old = #"""
        [{"trigger":{"url-filter":".*"},"action":{"type":"block"}},
         {"trigger":{"url-filter":"^amsite://artificial-minds\\.org/"},"action":{"type":"ignore-previous-rules"}},
         {"trigger":{"url-filter":"^https://artificial-minds\\.org/"},"action":{"type":"ignore-previous-rules"}},
         {"trigger":{"url-filter":"^https://www\\.artificial-minds\\.org/"},"action":{"type":"ignore-previous-rules"}},
         {"trigger":{"url-filter":"^about:"},"action":{"type":"ignore-previous-rules"}},
         {"trigger":{"url-filter":"^data:"},"action":{"type":"ignore-previous-rules"}},
         {"trigger":{"url-filter":"^blob:"},"action":{"type":"ignore-previous-rules"}}]
        """#
        // Both read and written again with sorted keys, so only their content is compared.
        func normal(_ s: String) throws -> String {
            let v = try JSONSerialization.jsonObject(with: Data(s.utf8))
            return String(decoding: try JSONSerialization.data(withJSONObject: v, options: [.sortedKeys, .withoutEscapingSlashes]), as: UTF8.self)
        }
        XCTAssertEqual(try normal(old), try normal(VisitCounter.contentRules(.off)))
    }

    // MARK: A count read back from its address

    func testCountFromAddress() throws {
        let c = try XCTUnwrap(VisitCounter.count(from: URL(string: count + "&t=About%20Pundir&q=%3Fx%3D1")!))
        XCTAssertEqual(c.path, "/about/about.html")
        XCTAssertEqual(c.referrer, "Artificial Minds iPhone App 1.0")
        XCTAssertEqual(c.screenWidth, "390")
        XCTAssertEqual(c.bot, "0")
        XCTAssertEqual(c.title, "About Pundir")
        XCTAssertEqual(c.query, "?x=1")
        XCTAssertFalse(c.event)
        XCTAssertTrue(c.line.hasPrefix("p=/about/about.html | r=Artificial Minds iPhone App 1.0 | s=390"))
        XCTAssertNil(VisitCounter.count(from: URL(string: "https://example.com/count?p=x")!))
    }

    /// count.js encodes with encodeURIComponent: a label with a comma and spaces comes back whole.
    func testSimulatorLabelSurvivesEncoding() throws {
        let label = "Artificial Minds iPad App 1.0, simulator"
        let enc = label.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(CharacterSet(charactersIn: "-_.!~*'()")))!
        let c = try XCTUnwrap(VisitCounter.count(from: URL(string: "https://artificialminds.goatcounter.com/count?p=%2F&r=\(enc)")!))
        XCTAssertEqual(c.referrer, label)
    }

    func testDryRunHookNamesTheHandler() {
        XCTAssertTrue(VisitCounter.dryRunHook.contains("messageHandlers.amcount.postMessage"))
        XCTAssertTrue(VisitCounter.dryRunHook.contains("'sendBeacon'"))
        XCTAssertFalse(VisitCounter.dryRunHook.contains("\u{2014}"))
    }

    /// The app's copy of count.js is the file GoatCounter publishes, byte for byte (its hash), and it still reads
    /// what the app relies on.
    func testBundledScriptMatchesItsHash() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let file = root.appendingPathComponent(VisitCounter.scriptResourceFolder)
            .appendingPathComponent(VisitCounter.scriptResource + "." + VisitCounter.scriptResourceExtension)
        let data = try Data(contentsOf: file)
        XCTAssertEqual(SHA256Hex.hash(data), VisitCounter.scriptSHA256)
        let js = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(js.contains("window.goatcounter = window.goatcounter || {}"), "keeps the label the app set")
        XCTAssertTrue(js.contains("vars.referrer === undefined ? goatcounter.referrer"), "reads the label as the referrer")
        XCTAssertTrue(js.contains("if (!goatcounter.no_onload)"), "no_onload stops the count")
        XCTAssertTrue(js.contains("document.visibilityState === 'prerender'"), "a prerendered page is not counted")
        XCTAssertTrue(js.contains("navigator.sendBeacon(url)"), "the dry run's hook takes the count here")
    }
}
