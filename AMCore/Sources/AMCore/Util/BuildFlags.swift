import Foundation

/// Switches that differ between a test build and a real one (Pundir, 14 December 2026: "have a test flag and have this
/// turned off for the simulator builds. Maybe we might use the flag for other things as well, so build it that way.").
///
/// One source of truth: `isTestBuild`, true in simulator builds. Each switch has a default for each kind of build, and
/// a UI test (or a person running a simulator) can set any switch either way:
/// - launch arguments `-flag.<name> YES` or `-flag.<name> NO`, or
/// - environment variable `AM_FLAG_<NAME>=1` or `=0` (YES, NO, true, false, on and off also work).
/// A launch argument wins over the environment, and only a Debug build reads either (`forApp`). A Release build takes the
/// defaults alone. A new switch is one more case and one more line in `defaultValue`.
public struct BuildFlags: Sendable, Equatable {
    /// THE ONE LINE THAT TURNS COUNTING ON. Whether this version of the app counts visits on real devices.
    ///
    /// Version 1 counts no visits (Pundir, 15 December 2026, 10:46 New York: "Lets turn off the counting for version 1.
    /// Don't take the code out, just use a flag to turn it off. We can turn it on in later releases."). With false, a
    /// device build runs the counter's mode "off", exactly as a simulator build does: the old rule list, the counter's
    /// script refused, nothing sent to any counter host.
    ///
    /// The release that turns counting on sets this to true, and in the same commit changes the privacy paperwork:
    /// `App/Resources/PrivacyInfo.xcprivacy` and `Submission/APP-PRIVACY.md` (section D holds the answers for that day).
    /// AMCore's tests check that the manifest and this line agree.
    public static let countVisitsOnDevices = false

    public enum Flag: String, CaseIterable, Sendable {
        /// The page's visit counter counts the visit. On devices it follows `countVisitsOnDevices` (off in version 1).
        /// Off in test builds.
        case countVisits
        /// With countVisits on, the count is built in full and then dropped before it leaves the app: the app's trace
        /// gets it, the counter never does (VisitCounter.Mode.dryRun). On in test builds, so a UI test that turns
        /// counting on with `-flag.countVisits YES` sends no visit to the live counter. Off in real builds.
        case countVisitsDryRun
        /// Settings > Send a message opens the About page's form in Safari. On in real builds. Off in test builds: the
        /// row then opens nothing and writes the address to the trace, so no test run sends a visit to the live site.
        /// Separate from counting (Pundir, 15 December 2026): the row opens Safari on a device whether or not the app
        /// counts visits.
        case openMessageForm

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

    /// The switches as the app reads them: a Debug build takes the overrides from its launch arguments and environment,
    /// a Release build ignores both and takes the defaults alone.
    public static func forApp(isTestBuild: Bool, isDebugBuild: Bool, arguments: [String], environment: [String: String]) -> BuildFlags {
        isDebugBuild ? BuildFlags(isTestBuild: isTestBuild, arguments: arguments, environment: environment)
                     : BuildFlags(isTestBuild: isTestBuild)
    }

    /// The default of each switch per kind of build. `countVisitsOnDevices` is a parameter only so the tests can show
    /// what a later release gets when that line is true.
    public static func defaultValue(_ flag: Flag, isTestBuild: Bool, countVisitsOnDevices: Bool = BuildFlags.countVisitsOnDevices) -> Bool {
        switch flag {
        case .countVisits: return isTestBuild ? false : countVisitsOnDevices
        case .countVisitsDryRun: return isTestBuild
        case .openMessageForm: return !isTestBuild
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
