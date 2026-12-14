import Foundation

/// The UI tests' launch switches. They exist in Debug builds only: a Release build (TestFlight, the App Store) holds
/// none of their names and every switch is off (App Review audit, item 23; sitting 9).
enum TestSwitch {
#if DEBUG
    private static func has(_ name: String) -> Bool { ProcessInfo.processInfo.arguments.contains(name) }
    static let uiTesting = has("-uiTesting")
    static let offline = has("-uiTestingOffline")
    static let netSlow = has("-uiTestingNetSlow")
    static let netFail = has("-uiTestingNetFail")
    static let widgets = has("-uiTestingWidgets")
    static let firstLaunch = has("-uiTestingFirstLaunch")
    static let freshFolder = has("-uiTestingFreshFolder")
    /// The trace alone, without what -uiTesting also does (the Home cards' motions stop after 8 s): the app as the
    /// owner sees it, timed (sitting 14).
    static let trace = has("-uiTestingTrace")
    /// WebKit's page process killed once in the reader (review R-01).
    static let killWebOnce = has("-uiTestingKillWebOnce")
    /// Under `-uiTesting` the app opens on Home at its top unless this asks it to come back where it was left (C-21).
    static let restore = has("-uiTestingRestore")
    /// The site does not answer while the system says the network is there (C-08: a site cut, a dead Wi-Fi).
    static let siteDown = has("-uiTestingSiteDown")
    /// A bare system tab view with the app's four tab names and nothing else: what the system itself does with them at
    /// a large text size (blind B-16: Experiments behind a chevron at XXXL and AX3 on the iPad mini).
    static let plainTabs = has("-uiTestingPlainTabs")
#else
    static let uiTesting = false
    static let offline = false
    static let netSlow = false
    static let netFail = false
    static let widgets = false
    static let firstLaunch = false
    static let freshFolder = false
    static let trace = false
    static let killWebOnce = false
    static let restore = false
    static let siteDown = false
    static let plainTabs = false
#endif
}
