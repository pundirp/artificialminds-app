import XCTest

/// Step 6 content, Part H search: every piece by its own title (typed as a person types it: plain hyphens and
/// apostrophes), and eleven phrases from the middle of the eleven essays (Testing/evidence/content/L7), each opened from
/// its first result to see the landing.
final class S6CSearchTests: S6CBase {

    let titles = [
        "Still Point Gallery", "Can Artificial Minds Feel? Search Me.", "The Mirror Search", "Human or Machine?",
        "The Grammar Trap", "The Stitched Movie", "Where the Light Begins", "Artificial Minds and the Law",
        "Who Learns Faster, a Toddler or a Chatbot?", "A Likely Story", "A Talking Machine of Your Own",
        "Who Killed Aldous Finch? A Transformer Explainer", "How Attention Works in a Transformer", "The AI-Future Canon",
        "Your Order Is on the Truck", "Folding a Protein, Folding a Shirt", "Same Camera, New Lens LoRA Fine-Tuning",
    ]

    /// Phrase, and the essay's title as the result row should name it.
    let phrases: [(String, String)] = [
        ("reports its feelings, or their", "Can Artificial Minds Feel"),
        ("view, anyone who contributes substantially", "Artificial Minds and the Law"),
        ("a big part of why", "Who Learns Faster"),
        ("it question after question and", "A Likely Story"),
        ("Mistral's models, DeepSeek's models, and", "A Talking Machine of Your Own"),
        ("in with one blunt fact", "Who Killed Aldous Finch"),
        ("run that kind of work", "How Attention Works"),
        ("a medium pushes into a", "The AI-Future Canon"),
        ("for credit requests checks the", "Your Order Is on the Truck"),
        ("the correct answer was the", "Folding a Protein"),
        ("three Qwen models ran short", "Same Camera"),
    ]

    func field() -> XCUIElement { app.textFields["search-field"].firstMatch }

    func openSearch() -> Bool {
        if field().exists { return true }
        let b = app.buttons["Search"].firstMatch
        guard b.waitForExistence(timeout: 8) else { say("SEARCH no Search button"); return false }
        b.tap()
        return field().waitForExistence(timeout: 8)
    }

    func type(_ q: String) {
        let f = field()
        f.tap(); usleep(400_000)
        let tip = app.buttons["Continue"].firstMatch
        if tip.exists && tip.isHittable { tip.tap(); usleep(400_000) }
        // Clear what is there: the field's own Clear button, then delete keys from the far right end as a fallback.
        let clear = app.buttons.matching(NSPredicate(format: "label ==[c] 'Clear'")).firstMatch
        if clear.exists && clear.isHittable { clear.tap(); usleep(500_000); f.tap(); usleep(300_000) }
        if let v = f.value as? String, !v.isEmpty, v != f.placeholderValue {
            f.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap(); usleep(300_000)
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 2))
        }
        let left = (f.value as? String) ?? ""
        if !left.isEmpty && left != f.placeholderValue { say("SEARCH field not empty before typing: '\(left.prefix(80))'") }
        f.typeText(q)
        if let v = f.value as? String, v != q { say("SEARCH field holds '\(v.prefix(120))' after typing '\(q)'") }
        sleep(2)
    }

    func rows() -> [XCUIElement] { app.buttons.matching(identifier: "search-row").allElementsBoundByIndex }

    /// Results as the tree has them: pieces (search-group) and their lines (search-row), in order.
    func results(_ n: Int = 6) -> String {
        nodes().filter { $0.id == "search-group" || $0.id == "search-row" }.prefix(n)
            .map { ($0.id == "search-group" ? "[piece] " : "[line] ") + $0.label.replacingOccurrences(of: "\n", with: " ") }
            .joined(separator: " || ")
    }

    func testS1Titles() {
        launch()
        sleep(3)
        guard openSearch() else { shot("no-search"); return }
        for (i, t) in titles.enumerated() {
            type(t)
            let ns = nodes()
            let groups = ns.filter { $0.id == "search-group" }.map { $0.label }
            let count = ns.first { $0.label.hasSuffix("results") || $0.label.hasSuffix("result") }?.label ?? "-"
            say("TITLE \(i + 1)\t\(t)\tfirst-piece=\(groups.first ?? "(none)")\tpieces=\(groups.count)\tcount=\(count)\t\(groups.prefix(4).joined(separator: " | "))")
            shot(String(format: "title-%02d", i + 1))
        }
    }

    func testS2Phrases() {
        launch()
        sleep(3)
        for (i, p) in phrases.enumerated() {
            guard openSearch() else { shot("no-search-\(i)"); return }
            type(p.0)
            let r = rows()
            say("PHRASE \(i + 1)\t\(p.0)\texpect=\(p.1)\trows=\(r.count)\t\(results(4).prefix(700))")
            shot(String(format: "phrase-%02d-results", i + 1))
            guard let first = r.first, first.exists else { continue }
            let t0 = Date()
            if first.isHittable { first.tap() } else { first.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            let shown = waitShown(40)
            sleep(4)
            shot(String(format: "phrase-%02d-landing", i + 1))
            sleep(4)
            shot(String(format: "phrase-%02d-landing-8s", i + 1))
            let words = p.0.components(separatedBy: " ").prefix(3).joined(separator: " ")
            let line = app.webViews.firstMatch.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
            let lf = line.exists ? line.frame : .zero
            say("LANDING \(i + 1)\tshown=\(String(format: "%.1f", shown))s\ttotal=\(String(format: "%.1f", Date().timeIntervalSince(t0)))s\tline-frame=\(lf)\tscreen=\(app.windows.firstMatch.frame)")
            say("LANDING-TRACE \(i + 1) " + traceSinceOpen(10))
            let back = app.buttons["Back"].firstMatch
            if back.exists && back.isHittable { back.tap(); sleep(2) }
        }
    }
}
