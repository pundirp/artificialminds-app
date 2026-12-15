import Foundation
import AMCore

/// The app's test flag (Pundir, 14 December 2026): AMCore's BuildFlags, read once. A simulator build is a test build.
/// In a Debug build a UI test can set any switch with a launch argument (`-flag.countVisits YES`) or an environment
/// variable (`AM_FLAG_COUNT_VISITS=1`); a Release build takes the defaults alone (`BuildFlags.forApp`).
/// Whether version 1 counts visits on devices is one line in AMCore: `BuildFlags.countVisitsOnDevices` (false).
enum AppBuildFlags {
    static let current: BuildFlags = {
        #if targetEnvironment(simulator)
        let test = true
        #else
        let test = false
        #endif
        #if DEBUG
        let debug = true
        #else
        let debug = false
        #endif
        let info = ProcessInfo.processInfo
        return BuildFlags.forApp(isTestBuild: test, isDebugBuild: debug, arguments: info.arguments, environment: info.environment)
    }()
}
