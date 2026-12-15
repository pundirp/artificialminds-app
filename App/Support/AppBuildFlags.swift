import Foundation
import AMCore

/// The app's test flag (Pundir, 14 December 2026): AMCore's BuildFlags, read once. A simulator build is a test build.
/// In a Debug build a UI test can set any switch with a launch argument (`-flag.countVisits YES`) or an environment
/// variable (`AM_FLAG_COUNT_VISITS=1`); a Release build takes the defaults alone.
enum AppBuildFlags {
    static let current: BuildFlags = {
        #if targetEnvironment(simulator)
        let test = true
        #else
        let test = false
        #endif
        #if DEBUG
        let info = ProcessInfo.processInfo
        return BuildFlags(isTestBuild: test, arguments: info.arguments, environment: info.environment)
        #else
        return BuildFlags(isTestBuild: test)
        #endif
    }()
}
