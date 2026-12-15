import Foundation

/// The site's own visit counter inside the app's reader (the owner's decision of 14 December 2026, 21:42 New York:
/// the reader counts visits on real devices, with the app's label). Version 1 ships with counting off on devices too
/// (Pundir, 15 December 2026): `BuildFlags.countVisitsOnDevices` is false, so every build of version 1 is in mode off.
/// The code stays for the release that sets that line to true.
///
/// Every counted page carries `<script data-goatcounter="https://artificialminds.goatcounter.com/count" async
/// src="//gc.zgo.at/count.js">`. Pages load under `amsite://artificial-minds.org/`, so the script's address resolves to
/// `amsite://gc.zgo.at/count.js`. The app serves that one address from its own copy of count.js (byte-equal to the
/// file GoatCounter publishes, checked by its SHA-256), so no outside script is fetched and nothing new runs in the
/// page. The only request that leaves for the counter is the count itself, to `https://artificialminds.goatcounter.com/count?...`.
///
/// Three modes, from BuildFlags:
/// - off (simulator builds, and every build of version 1): both addresses stay blocked by the rule list and the scheme handler; count.js never runs.
/// - dry run (countVisits on in a test build): count.js runs and builds the count; a hook in the page hands the count's
///   address to the app's trace and drops it. The count's host stays blocked by the rule list as a second guard.
/// - on (real devices, once `BuildFlags.countVisitsOnDevices` is true): count.js runs and the count goes to the counter.
public enum VisitCounter {
    public enum Mode: String, Sendable, Equatable {
        case off, dryRun, on

        /// count.js is served to the page.
        public var runsScript: Bool { self != .off }
        /// The count may leave the app.
        public var sendsCount: Bool { self == .on }
    }

    public static func mode(_ flags: BuildFlags) -> Mode {
        guard flags.isOn(.countVisits) else { return .off }
        return flags.isOn(.countVisitsDryRun) ? .dryRun : .on
    }

    /// The script's address as a page under the app's scheme asks for it ("//gc.zgo.at/count.js" resolved).
    public static let scriptHost = "gc.zgo.at"
    public static let scriptPath = "/count.js"
    /// The app's copy, in the bundle's Contract folder.
    public static let scriptResource = "count"
    public static let scriptResourceExtension = "js"
    public static let scriptResourceFolder = "Contract/counter"
    /// SHA-256 of count.js as gc.zgo.at served it on 15 December 2026 (9213 bytes, Last-Modified 28 July 2026). The
    /// app serves its copy only when it matches.
    public static let scriptSHA256 = "792b7abd26c1fb6ae62906833e09a301251e2641816e69e4f95aba518f3fe3f0"

    /// The count address the pages name in data-goatcounter.
    public static let countHost = "artificialminds.goatcounter.com"
    public static let countPath = "/count"

    /// True only for `amsite://gc.zgo.at/count.js` exactly (no query, user, port or other path), and only when the
    /// mode runs the script.
    public static func servesScript(_ url: URL, mode: Mode) -> Bool {
        guard mode.runsScript,
              url.scheme?.lowercased() == SiteURL.scheme,
              url.host?.lowercased() == scriptHost,
              url.port == nil, url.user == nil, url.password == nil, url.query == nil,
              let c = URLComponents(url: url, resolvingAgainstBaseURL: false), c.percentEncodedPath == scriptPath
        else { return false }
        return true
    }

    /// True for a count request: https, the counter's host exactly, the path /count, with a query.
    public static func isCountRequest(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https", url.host?.lowercased() == countHost,
              url.port == nil, url.user == nil, url.password == nil,
              let c = URLComponents(url: url, resolvingAgainstBaseURL: false), c.percentEncodedPath == countPath,
              c.percentEncodedQuery != nil
        else { return false }
        return true
    }

    // MARK: The content rule list

    /// The rule list's name in WebKit's store, one per mode, so a list compiled for one mode is never taken for another.
    public static func ruleListIdentifier(_ mode: Mode) -> String {
        switch mode {
        case .off: return "am-site-only"
        case .dryRun: return "am-site-count-script"
        case .on: return "am-site-count"
        }
    }

    /// Every host but the site is blocked (technical design, sections 3 and 14). https on the site stays allowed for
    /// absolute addresses a page may hold. The counter adds at most two exceptions: the script's one address when the
    /// mode runs it, and the count address when the mode sends it. Later rules win (WebKit's ignore-previous-rules).
    public static func contentRules(_ mode: Mode) -> String {
        var filters = [
            #"^amsite://artificial-minds\.org/"#,
            #"^https://artificial-minds\.org/"#,
            #"^https://www\.artificial-minds\.org/"#,
            #"^about:"#,
            #"^data:"#,
            #"^blob:"#,
        ]
        if mode.runsScript { filters.append(#"^amsite://gc\.zgo\.at/count\.js$"#) }
        if mode.sendsCount { filters.append(#"^https://artificialminds\.goatcounter\.com/count\?"#) }
        var rules: [[String: Any]] = [["trigger": ["url-filter": ".*"], "action": ["type": "block"]]]
        for f in filters { rules.append(["trigger": ["url-filter": f], "action": ["type": "ignore-previous-rules"]]) }
        let data = (try? JSONSerialization.data(withJSONObject: rules, options: [.sortedKeys, .withoutEscapingSlashes])) ?? Data("[]".utf8)
        return String(decoding: data, as: UTF8.self)
    }

    // MARK: The dry run

    /// The message handler's name, in the page's own world, in a dry run only.
    public static let dryRunHandlerName = "amcount"

    /// A dry run's hook, in the page's own world at document start: count.js sends its count with
    /// `navigator.sendBeacon` and makes an image only when that returns false. The hook answers true and hands the
    /// address to the app instead, so the count is built in full and never sent.
    public static let dryRunHook = """
    (function () {
      var drop = function (u) {
        try { window.webkit.messageHandlers.\(dryRunHandlerName).postMessage(String(u)); } catch (e) {}
        return true;
      };
      try { Object.defineProperty(navigator, 'sendBeacon', { value: drop, configurable: true, writable: true }); }
      catch (e) { navigator.sendBeacon = drop; }
    })();
    """

    /// What one count holds, read back from its address (count.js's get_data and url).
    public struct Count: Equatable, Sendable {
        public var path: String
        public var referrer: String
        public var title: String
        public var screenWidth: String
        public var bot: String
        public var query: String
        public var event: Bool

        /// One line for the trace.
        public var line: String {
            "p=\(path) | r=\(referrer) | s=\(screenWidth) | b=\(bot) | q=\(query) | e=\(event) | t=\(title.prefix(40))"
        }
    }

    /// The count an address holds, or nil when the address is not a count request.
    public static func count(from url: URL) -> Count? {
        guard isCountRequest(url), let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        var v: [String: String] = [:]
        for i in items where v[i.name] == nil { v[i.name] = i.value ?? "" }
        return Count(path: v["p"] ?? "", referrer: v["r"] ?? "", title: v["t"] ?? "", screenWidth: v["s"] ?? "",
                     bot: v["b"] ?? "", query: v["q"] ?? "", event: v["e"] == "true")
    }
}
