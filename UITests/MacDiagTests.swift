#if targetEnvironment(macCatalyst)
import XCTest

/// TEMPORARY (branch mac/diag only): prints the Mac app's accessibility tree, so the Mac journeys can be written
/// against the element types Catalyst really gives.
final class MacDiagTests: XCTestCase {
    func testDump() {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
        app.launch()
        sleep(12)
        print("=== DIAG launch ===\n\(app.debugDescription)\n=== END ===")
        print("=== DIAG menubar ===\n\(app.menuBars.firstMatch.debugDescription)\n=== END ===")
        let latest = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Latest' OR title == 'Latest'")).firstMatch
        if latest.exists { latest.click() }
        sleep(5)
        print("=== DIAG latest ===\n\(app.debugDescription)\n=== END ===")
        app.typeKey("f", modifierFlags: .command)
        sleep(4)
        print("=== DIAG cmdF ===\n\(app.windows.firstMatch.debugDescription)\n=== END ===")
    }
}
#endif
