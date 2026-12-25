final class ProofTests: FingerCase {
    func testNobodyAskedFor() {
        launch()
        app.buttons["x"].tap()
    }
}
