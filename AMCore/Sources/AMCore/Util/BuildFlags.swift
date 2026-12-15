import Foundation

/// Switches that differ between a test build and a real one (Pundir, 14 December 2026: "have a test flag and have this
/// turned off for the simulator builds. Maybe we might use the flag for other things as well, so build it that way.").
///
/// One source of truth: `isTestBuild`, true in simulator builds. Each switch has a default for each kind of build, and
/// a UI test (or a person running a simulator) can set any switch either way:
/// - launch arguments `-flag.<name> YES` or `-flag.<name> NO`, or
/// - environment variable `AM_FLAG_<NAME>=1` or `=0` (YES, NO, true, false, on and off also work).
/// A launch argument wins over the environment. A new switch is one more case and one more line in `defaultValue`.
public struct BuildFlags: Sendable, Equatable {
    public enum Flag: String, CaseIterable, Sendable {
        /// The page's visit counter counts the visit. Off in test builds.
        case countVisits
        /// With countVisits on, the count is built in full and then dropped before it leaves the app: the app's trace
        /// gets it, the counter never does (VisitCounter.Mode.dryRun). On in test builds, so a UI test that turns
        /// counting on with `-flag.countVisits YES` sends no visit to the live counter. Off in real builds.
        case countVisitsDryRun

        /// The environment variable's name: AM_FLAG_COUNT_VISITS.
        public var environmentName: String {
            var out = "AM_FLAG_"
            for c in rawValue {
                if c.isUppercase { out += "_" }
                out += c.uppercased()
            }
            return out
        }

        /// The launch argument's name: -flag.countVisits.
        public var argumentName: String { "-flag.\(rawValue)" }
    }

    /// A simulator build (`#if targetEnvironment(simulator)` in the app).
    public let isTestBuild: Bool
    public let overrides: [Flag: Bool]

    public init(isTestBuild: Bool, overrides: [Flag: Bool] = [:]) {
        self.isTestBuild = isTestBuild
        self.overrides = overrides
    }

    /// The switches as the launch arguments and environment set them.
    public init(isTestBuild: Bool, arguments: [String], environment: [String: String]) {
        var o: [Flag: Bool] = [:]
        for flag in Flag.allCases {
            if let v = environment[flag.environmentName].flatMap(Self.parse) { o[flag] = v }
            if let i = arguments.lastIndex(of: flag.argumentName), i + 1 < arguments.count, let v = Self.parse(arguments[i + 1]) {
                o[flag] = v
            }
        }
        self.init(isTestBuild: isTestBuild, overrides: o)
    }

    public static func defaultValue(_ flag: Flag, isTestBuild: Bool) -> Bool {
        switch flag {
        case .countVisits: return !isTestBuild
        case .countVisitsDryRun: return isTestBuild
        }
    }

    public func isOn(_ flag: Flag) -> Bool {
        overrides[flag] ?? Self.defaultValue(flag, isTestBuild: isTestBuild)
    }

    static func parse(_ s: String) -> Bool? {
        switch s.lowercased() {
        case "1", "yes", "true", "on": return true
        case "0", "no", "false", "off": return false
        default: return nil
        }
    }
}
