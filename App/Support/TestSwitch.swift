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
    /// Everything LastPlace keeps is removed at launch, so a test of the return starts from a known state.
    static let forgetPlace = has("-uiTestingForgetPlace")
    /// The site does not answer while the system says the network is there (C-08: a site cut, a dead Wi-Fi).
    static let siteDown = has("-uiTestingSiteDown")
    /// A bare system tab view with the app's four tab names and nothing else: what the system itself does with them at
    /// a large text size (blind B-16: Experiments behind a chevron at XXXL and AX3 on the iPad mini).
    static let plainTabs = has("-uiTestingPlainTabs")
    /// The icons behave as with the system's Reduce Motion, which a test cannot switch on (MovingInk).
    static let still = has("-uiTestingReduceMotion")
    /// Buttons at Settings' foot that adjust the slider as VoiceOver does, which a test cannot (AdjustProbe).
    /// `-uiTestingAdjust size-slider`: for the control of that name.
    static let adjust: String? = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-uiTestingAdjust"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }()
    /// Pictures from the network answer only after 20 s (step 4, F21: the viewer must not wait blank for them).
    static let picturesSlow = has("-uiTestingPicturesSlow")
    /// Step 6, F3 (iPads): `-uiTestingCutAt 25 -uiTestingCutFor 40`: every request fails as with no connection from 25 s
    /// after launch for 40 s, while the system's path stays up (the testers' site cut that begins mid-session).
    static let cutAt: Double? = value("-uiTestingCutAt")
    static let cutFor: Double = value("-uiTestingCutFor") ?? 3600
    /// `-uiTestingOpeningAt 1316`: the app's opening stands still at that millisecond after its drop, for 20 s at most (Opening). It then begins with
    /// the drop. `-uiTestingOpeningAt -775`: that long before the drop, in the television.
    static let openingAt: Double? = value("-uiTestingOpeningAt")
    /// `-uiTestingJuggleAt 300`: the juggle of the name in Home's bar stands still at that millisecond for 15 s, then goes on (LogoTap).
    static let juggleAt: Double? = value("-uiTestingJuggleAt")
    /// fix/f18-address: `-uiTestingReopenPause 6`: the kept screen comes back 6 s after the tabs are ready (0.35 s
    /// otherwise), so a test can hand the app an address inside that pause.
    static let reopenPause: Double? = value("-uiTestingReopenPause")
    /// fix/f18-address: `-uiTestingLateAddress <url>`: 4 s after the tabs are ready the app takes this address as if
    /// it came from outside while running (openFromOutside), after a kept screen has come back. XCUIApplication.open
    /// quits a running app first, so a test cannot hand a running app an address any other way.
    static let lateAddress: URL? = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-uiTestingLateAddress"), i + 1 < a.count else { return nil }
        return URL(string: a[i + 1])
    }()
    /// Follow the site (17 December 2026): `-uiTestingSiteAt <port>` sends every request for the site to a test server
    /// on this machine's loopback address, 127.0.0.1, at that port (LocalSiteClient). Nothing reaches the live site.
    static let siteAt: UInt16? = value("-uiTestingSiteAt").flatMap { UInt16(exactly: $0) }
    /// `-uiTestingWatchFile hero.webp`: the last "served" line of the reader's trace for that file name is kept apart
    /// (AppModel.watchedFile), so a test can read which copy of one file a page got, and its size.
    static let watchFile: String? = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-uiTestingWatchFile"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }()
    /// `-uiTestingAskAgainAt 12`: the app asks the site for its list every 12 s from its start on. Once was not enough: on a slow Mac it was over before the test was there.
    static let askAgainAt: Double? = value("-uiTestingAskAgainAt")
    private static func value(_ name: String) -> Double? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
        return Double(a[i + 1])
    }
    /// Step 6, A28, a measure for the owner's choice only: Continue reading on Home stops growing at XXXL, as the
    /// introduction and the bands do. The shipped app does not do this.
    static let a28CapContinue = has("-uiTestingA28CapContinue")
    /// Step 7c diagnostics (DrawDiag): the web view's and the page's state at each step of a reader's opening, in the
    /// trace. Off in ci.yml's runs, so its page probes never change their timings.
    static let drawTrace = has("-uiTestingDrawTrace")
    /// `-uiTestingOld F1,F21`: those step 4 fixes run as before them, so one run compares before and after.
    static func old(_ fix: String) -> Bool { oldFixes.contains(fix) }
    private static let oldFixes: Set<String> = list("-uiTestingOld")
    /// `-uiTestingForce NOPAINT,NOSTART,NOLOAD`: the reader's bad cases on demand (step 7b, S7-firstrun-03). NOPAINT: the
    /// page never says it is drawn. NOSTART: a web view made to load a page again (the step 7 defence,
    /// `-uiTestingOld RELOAD`) never starts its load. NOLOAD: none of the loads of the first page the reader opens in this
    /// launch is asked for (since step 7e: the first, the one asked again and the second web view's), so nothing starts.
    /// SWALLOW1 (step 7e): the reader's first load is not asked for, and asking again starts it. SWALLOW2: both loads of
    /// the first web view are not asked for, and the second web view starts it (SiteWebView.swallowLeft).
    /// SPARESILENT (step 7e): a spare's blank page never counts as loaded, so its page process seems never to answer.
    /// STOREFULL: the device is full as soon as the gallery's pictures are to be kept.
    /// PICTURESLATE: each full-size picture of the Gallery takes a fifth of a second more. PICTURESMISS: about one in four of them is
    /// refused at first (RoughPicturesClient).
    /// SLOWCOVERS: screens go up and down five times slower, as on a phone that is short of time (fix-reader2, F7R).
    /// LINECANCEL: the picture viewer's line loses its touch to another gesture after 2.5 s (PictureLine).
    /// LINETURN: the window turns on its side 2 s after a finger takes hold of that line. The test tool cannot turn the device while
    /// it holds a finger down.
    /// SLOWPICTURES: a picture on its way from its thumbnail or back, the corners after a zoom and the grip's way to a new place take ten times as long, so that a
    /// test on a busy Mac sees them (Calm).
    /// OPENING: the app's opening plays, which it does not under `-uiTesting` alone. SLOWOPENING: it begins with the drop and takes
    /// ten times as long.
    /// SLOWSTART: the app loads for 8 s before its tabs come.
    /// STILLENDS: with `-uiTestingReduceMotion`, that setting goes off a second after a finger comes down on the logo (InkPress).
    /// PLAINNAME: the logo in the bars is drawn as nothing but the drawing, to lay the real one at rest beside it (InkPress).
    /// KILLFARDOWN: with `-uiTestingKillWebOnce`, the page's process ends 6 s after the reader has gone more than a screen down the page.
    /// KILLEXPERIMENT: with it, the process of the first experiment's page ends, 6 s after that page has loaded.
    /// ASKONTHEWAY: the app asks the site for its list a tenth of a second after a tap on the chosen tab, while the list is on its way to its top.
    /// BUSY: the main thread is held most of the time for 6 s from an address's arrival, as on a slow machine.
    static func force(_ name: String) -> Bool { forced.contains(name) }
    private static let forced: Set<String> = list("-uiTestingForce")
    private static func list(_ name: String) -> Set<String> {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: name), i + 1 < a.count else { return [] }
        return Set(a[i + 1].split(separator: ",").map(String.init))
    }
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
    static let forgetPlace = false
    static let siteDown = false
    static let plainTabs = false
    static let still = false
    static let adjust: String? = nil
    static let picturesSlow = false
    static let a28CapContinue = false
    static let drawTrace = false
    static let cutAt: Double? = nil
    static let cutFor: Double = 0
    static let openingAt: Double? = nil
    static let juggleAt: Double? = nil
    static let reopenPause: Double? = nil
    static let lateAddress: URL? = nil
    static let siteAt: UInt16? = nil
    static let askAgainAt: Double? = nil
    static let watchFile: String? = nil
    static func old(_ fix: String) -> Bool { false }
    static func force(_ name: String) -> Bool { false }
#endif
}
