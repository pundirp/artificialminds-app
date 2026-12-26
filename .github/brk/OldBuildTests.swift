import XCTest
/// Temporary: runs against main's app (build 48): chooses 135 percent and keeps the gallery, as a reader has before the update.
final class OldBuildTests: FingerCase {
    func testLeaveAReadersChoices() {
        launch(.keeping, ["-uiTestingSiteAt", ProcessInfo.processInfo.environment["AM_KEEP_PORT"] ?? "0"])
        let list = openSettings(), size = app.buttons["size-135"].firstMatch
        bring(size, "135", in: list); tap(size, "135"); until("135 is chosen") { size.isSelected }
        let k = app.buttons["Keep"].firstMatch; bring(k, "Keep", in: list); tap(k, "Keep")
        let kept = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Kept on this device'")).firstMatch
        appears(kept, "the gallery is kept", within: 90); say("old build: \(kept.label)")
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "brk-se-old-build"; a.lifetime = .keepAlways; add(a)
        sleep(2)
    }
}
