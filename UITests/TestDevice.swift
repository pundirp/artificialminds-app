import XCTest

/// What every test file needs to know about the device it runs on: its name for the screenshots, whether it is the
/// Mac, the tab buttons and the picture of the screen. On the iPhone, the iPad and the Duo each returns what the files
/// did before (December 2026, the Mac app).
enum TestDevice {
    /// "iphone", "ipad", "duo" or "mac": CI says which (TEST_RUNNER_AM_DEVICE, which reaches the tests as AM_DEVICE);
    /// otherwise the Mac by its build, the others by the idiom.
    static var name: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        #if targetEnvironment(macCatalyst)
        return "mac"
        #else
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
        #endif
    }

    /// The Mac app (Mac Catalyst). Known when the tests are built, so it does not hang on the runner's own idiom.
    static var isMac: Bool {
        #if targetEnvironment(macCatalyst)
        return true
        #else
        return false
        #endif
    }

    /// The iPad, and never the Mac (whose test runner may report the pad idiom). Tests that want the large screen say
    /// for themselves whether the Mac follows the iPad.
    static var isPad: Bool { !isMac && UIDevice.current.userInterfaceIdiom == .pad }

    /// A tab's button. On the iPad (iOS 27) the floating tab bar exposes each tab twice, as a cell and as a button, so
    /// the query takes the first match (sitting 2, CI run 1). On the Mac the tab view stands as a sidebar, whose tabs
    /// may be cells, outline rows or radio buttons rather than buttons, so any of those with the tab's name will do.
    static func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
        #if targetEnvironment(macCatalyst)
        // UNCHECKED (Mac): which element type the Catalyst sidebar gives its rows.
        let kinds: [UInt] = [XCUIElement.ElementType.button, .cell, .outlineRow, .radioButton].map(\.rawValue)
        return app.descendants(matching: .any)
            .matching(NSPredicate(format: "elementType IN %@ AND (label == %@ OR title == %@)", kinds, name, name))
            .firstMatch
        #else
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
        #endif
    }

    /// On the Mac, every `tap()` in the tests becomes a mouse click. CI's probe (run 49324760760) showed XCUITest's
    /// taps reaching nothing in the Mac app (the sidebar, the bar's Search) while `click`, XCTest's Mac click, chose
    /// Latest and opened Search. The Catalyst headers leave `click` out, so its code is put in place of `tap`'s at run
    /// time, once, for elements and for coordinates. Nothing on the iPhone, the iPad and the Duo.
    static func useMacClicks() {
        #if targetEnvironment(macCatalyst)
        _ = macClicksInstalled
        #endif
    }

    #if targetEnvironment(macCatalyst)
    private static let macClicksInstalled: Void = {
        for cls in [XCUIElement.self, XCUICoordinate.self] as [AnyClass] {
            for (from, to) in [("tap", "click"), ("doubleTap", "doubleClick")] {
                guard let tap = class_getInstanceMethod(cls, NSSelectorFromString(from)),
                      let click = class_getInstanceMethod(cls, NSSelectorFromString(to)) else {
                    print("AM-CLICKS no \(to) on \(cls)")
                    continue
                }
                method_setImplementation(tap, method_getImplementation(click))
            }
        }
    }()
    #endif

    /// Shows a section: a tap on its tab on the iPhone, the iPad and the Duo; on the Mac the Go menu's Command-1 to
    /// Command-4, since CI's clicks on the sidebar did not choose a tab (run 49306228173) while the keys did (M3).
    static func show(_ name: String, in app: XCUIApplication) {
        #if targetEnvironment(macCatalyst)
        let order = ["Home", "Latest", "Gallery", "Experiments"]
        if let i = order.firstIndex(of: name) {
            app.typeKey("\(i + 1)", modifierFlags: .command)
            return
        }
        #endif
        tab(name, in: app).tap()
    }

    /// Opens Search: the bar's button on the iPhone, the iPad and the Duo; Command-F (Go menu) on the Mac.
    static func openSearch(in app: XCUIApplication) {
        #if targetEnvironment(macCatalyst)
        app.typeKey("f", modifierFlags: .command)
        #else
        app.buttons["Search"].firstMatch.tap()
        #endif
    }

    /// Opens Settings: the bar's button on the iPhone, the iPad and the Duo; Command-comma (the app menu) on the Mac.
    static func openSettings(in app: XCUIApplication) {
        #if targetEnvironment(macCatalyst)
        app.typeKey(",", modifierFlags: .command)
        #else
        app.buttons["Settings"].firstMatch.tap()
        #endif
    }

    /// The picture for a shot: the whole screen.
    static func screenshot(_ app: XCUIApplication, screen: Bool = false) -> XCUIScreenshot {
        // On the Mac the window nearly fills the runner's 1024 by 768 screen, so the screen is taken there too: asking
        // for the window is a query, and over an experiment's web page a query ran past its limit (run 49355437640).
        return XCUIScreen.main.screenshot()
    }

    /// An alert. On the Mac, UIKit's alert may stand as a sheet or a dialog on the window rather than an alert.
    static func alert(in app: XCUIApplication) -> XCUIElement {
        #if targetEnvironment(macCatalyst)
        // A Catalyst alert stands as a sheet on the window labelled "alert" (run 49425760922's dump). Other sheets,
        // such as a presented screen, are not alerts.
        let predicate = NSPredicate(format: "elementType == %d OR elementType == %d OR (elementType == %d AND label == 'alert')",
                                    XCUIElement.ElementType.alert.rawValue, XCUIElement.ElementType.dialog.rawValue,
                                    XCUIElement.ElementType.sheet.rawValue)
        return app.descendants(matching: .any).matching(predicate).firstMatch
        #else
        return app.alerts.firstMatch
        #endif
    }

    /// The share sheet. On the iPhone and the iPad, the system's activity view (or its Close button); on the Mac the
    /// share menu Catalyst shows instead, or a popover.
    static func shareSheetShown(in app: XCUIApplication, timeout: TimeInterval = 5) -> Bool {
        #if targetEnvironment(macCatalyst)
        // UNCHECKED (Mac): Catalyst's share picker is a menu of services; the activity view may come as a popover.
        let kinds: [UInt] = [XCUIElement.ElementType.menu, .popover, .sheet].map(\.rawValue)
        let picker = app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@", kinds)).firstMatch
        return picker.waitForExistence(timeout: timeout) || app.otherElements["ActivityListView"].firstMatch.exists
        #else
        let sheet = app.otherElements["ActivityListView"].firstMatch
        let close = app.buttons["Close"].firstMatch
        return sheet.waitForExistence(timeout: timeout) || close.waitForExistence(timeout: 1)
        #endif
    }
}

extension XCUIApplication {
    /// On the Mac, the screen's elements printed to the test log when an expected one is missing (CI cannot download
    /// the result bundle's attachments here). Nothing on the iPhone and the iPad.
    func dumpOnMac(_ why: String) {
        #if targetEnvironment(macCatalyst)
        // The menu bar's items are left out, and the tree's last part is kept when it is long: a sheet or a cover
        // (the picture viewer) stands after the tab's own content, which filled the whole dump before.
        let lines = debugDescription.split(separator: "\n").filter { !$0.contains("MenuItem") && !$0.contains("MenuBarItem") && !$0.contains("Menu, ") }
        let text = lines.joined(separator: "\n")
        let cut = text.count > 12000 ? "…\n" + String(text.suffix(12000)) : text
        print("AM-DUMP \(why)\n" + cut)
        #endif
    }

    /// The page's web content, to swipe or to search in. On the Mac a WKWebView may not stand as a web view in the
    /// accessibility tree (run 49228516099 found none), so there the window stands in when no web view is found.
    var webPage: XCUIElement {
        let web = webViews.firstMatch
        #if targetEnvironment(macCatalyst)
        if !web.exists { return windows.firstMatch }
        #endif
        return web
    }
}

extension XCUIElement {
    /// A swipe up (to see what is further down) on the iPhone, the iPad and the Duo. On the Mac the application has no
    /// hit point to swipe on (run 49228516099), and a mouse drag does not scroll, so there it is the mouse wheel over
    /// the window (or over this element): `scrollByDeltaX:deltaY:`, XCTest's Mac scroll, found at run time since the
    /// Catalyst headers leave it out. Without it, a drag on the window.
    func swipeUpOrScroll(velocity: XCUIGestureVelocity = .default) {
        #if targetEnvironment(macCatalyst)
        macScroll(towardEnd: true, velocity: velocity)
        #else
        swipeUp(velocity: velocity)
        #endif
    }

    /// A swipe down (back toward the top); the mouse wheel the other way on the Mac.
    func swipeDownOrScroll(velocity: XCUIGestureVelocity = .default) {
        #if targetEnvironment(macCatalyst)
        macScroll(towardEnd: false, velocity: velocity)
        #else
        swipeDown(velocity: velocity)
        #endif
    }

    #if targetEnvironment(macCatalyst)
    /// A turn of the mouse wheel over the element's middle. It goes through a coordinate, which needs no hit point:
    /// run 49355437640 found no hit point for the reader's web view, and a wheel sent to the window left Latest's
    /// list where it was. For the whole app it turns over the middle of the first scroll view, else the window's.
    private func macScroll(towardEnd: Bool, velocity: XCUIGestureVelocity) {
        // A wheel turned toward the user (negative) shows what is further down.
        let amount: CGFloat = velocity.rawValue >= XCUIGestureVelocity.fast.rawValue ? 900 : 300
        macWheel(towardEnd ? -amount : amount)
    }

    /// The Mac's wheel by a set amount (negative: further down), for a test that brings one element into a band of
    /// the window: the usual step of 900 points jumped over that band both ways (LinksBetween, run 49442072978).
    func macWheel(_ dy: CGFloat) {
        var area: XCUIElement = self
        if let app = self as? XCUIApplication {
            let list = app.scrollViews.firstMatch
            area = list.exists ? list : app.windows.firstMatch
        }
        let towardEnd = dy < 0
        let sel = NSSelectorFromString("scrollByDeltaX:deltaY:")
        let middle = area.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        // Whether the list moved, read from its first text (not inside a web page, whose texts are slow to query).
        let watch = area.elementType != .webView
        let marker = area.staticTexts.firstMatch
        let before = watch && marker.exists ? marker.frame.minY : .nan
        if middle.responds(to: sel), let m = middle.method(for: sel) {
            typealias Scroll = @convention(c) (AnyObject, Selector, CGFloat, CGFloat) -> Void
            unsafeBitCast(m, to: Scroll.self)(middle, sel, 0, dy)
        } else if area.responds(to: sel), let m = area.method(for: sel) {
            typealias Scroll = @convention(c) (AnyObject, Selector, CGFloat, CGFloat) -> Void
            unsafeBitCast(m, to: Scroll.self)(area, sel, 0, dy)
        } else if towardEnd {
            middle.press(forDuration: 0.05, thenDragTo: area.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)))
        } else {
            middle.press(forDuration: 0.05, thenDragTo: area.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)))
        }
        let after = watch && marker.exists ? marker.frame.minY : .nan
        print("AM-SCROLL coordinate \(middle.responds(to: sel)), dy \(dy), area \(area.elementType.rawValue), moved \(before) -> \(after)")
    }
    #endif
}
