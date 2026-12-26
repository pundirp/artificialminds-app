import XCTest

/// The slider of the text size in Settings, by its places: a small A, a line with four stops, a large A and a black handle
/// (App/Support/SheetParts.swift, SheetSlider). To the test tool it is one element, as it is to VoiceOver: its value is the
/// name of the chosen size. The older tests in UITests/ use it too.
struct SizeSlider {
    static let names = [100: "Standard 100%", 110: "Medium 110%", 120: "Large 120%", 135: "Extra large 135%"]
    static let sizes = [100, 110, 120, 135]

    let app: XCUIApplication
    var element: XCUIElement { app.descendants(matching: .any).matching(identifier: "size-slider").firstMatch }
    /// The chosen size's name; empty when there is no slider.
    var name: String { element.exists ? element.value as? String ?? "" : "" }

    /// How much larger its letters and its handle are than at the system's usual text size. They stop growing at xxxLarge.
    var unit: CGFloat { app.launchArguments.contains { $0.hasPrefix("UICTContentSizeCategoryAccessibility") || $0.hasSuffix("CategoryXXXL") } ? 23.0 / 17 : 1 }

    /// The middle of a stop on the line, which runs 28 points over the element's foot.
    func stop(_ percent: Int) -> CGPoint {
        let f = element.frame, from = f.minX + 12 * unit + 26, to = f.maxX - 20 * unit - 26
        return CGPoint(x: from + (to - from) * CGFloat(Self.sizes.firstIndex(of: percent) ?? 0) / 3, y: f.maxY - 28)
    }

    /// The box under it with an article's words.
    var preview: CGRect {
        let f = element.frame
        return CGRect(x: f.minX, y: f.maxY + 4, width: f.width, height: 114)
    }

    /// Between each A and the handle on the stop next to it.
    var gaps: [CGRect] {
        let first = stop(100), last = stop(135)
        return [first.x - 24, last.x + 21].map { CGRect(x: $0, y: first.y - 24, width: 3, height: 48) }
    }

    /// A finger on a stop.
    func choose(_ percent: Int) { at(stop(percent)).press(forDuration: 0.07) }

    /// A finger on the small A, or on the large one.
    func step(larger: Bool) {
        let f = element.frame
        at(CGPoint(x: larger ? f.maxX - 10 * unit : f.minX + 6 * unit, y: f.maxY - 28)).press(forDuration: 0.07)
    }

    /// A finger takes the handle at one stop and lets it go `off` points beside another.
    func drag(from a: Int, to b: Int, off: CGFloat) {
        let end = stop(b)
        at(stop(a)).press(forDuration: 0.1, thenDragTo: at(CGPoint(x: end.x + off, y: end.y)), withVelocity: 300, thenHoldForDuration: 0.3)
    }

    private func at(_ p: CGPoint) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)) }
}

extension FingerCase {
    var sizeSlider: SizeSlider { SizeSlider(app: app) }

    /// Where the black handle stands, read from a picture: 7 points under the line, where neither the line nor a stop reaches.
    func handle(of slider: SizeSlider, in shot: UIImage = XCUIScreen.main.screenshot().image) -> CGFloat? {
        let first = slider.stop(100), last = slider.stop(135)
        let part = CGRect(x: (first.x - 20).rounded(), y: (first.y + 6).rounded(), width: (last.x - first.x + 40).rounded(), height: 2)
        guard let line = points(part, in: shot).first else { return nil }
        let dark = line.indices.filter { line[$0] < 90 }
        return dark.isEmpty ? nil : part.minX + CGFloat(dark.reduce(0, +)) / CGFloat(dark.count) + 0.5
    }

    /// How far the lines of the preview stand from each other, by the tops of its first and third line.
    func linePitch(of slider: SizeSlider) -> CGFloat? {
        let box = slider.preview.insetBy(dx: 14, dy: 0), rows = points(box, in: XCUIScreen.main.screenshot().image)
        var tops: [Int] = [], blank = true
        for (y, row) in rows.enumerated() {
            let ink = row.contains { $0 < 175 }
            if ink, blank { tops.append(y) }
            blank = !ink
        }
        return tops.count < 3 ? nil : CGFloat(tops[2] - tops[0]) / 2
    }
}
