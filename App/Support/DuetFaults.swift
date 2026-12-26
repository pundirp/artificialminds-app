import Foundation

/// Duet, brief 6: the page's side of the faults that are put back (TestSwitch.duet). Scratch branch, goes nowhere.
enum DuetFaults {
    static func script(_ js: String) -> String {
        var js = js
        func without(_ fault: String, _ old: String, _ new: String = "") {
            guard TestSwitch.duet(fault) else { return }
            precondition(js.contains(old), "Duet: the fault \(fault) does not fit")
            js = js.replacingOccurrences(of: old, with: new)
        }
        without("mark", "markChapter(now, pendingLine);")
        without("timeline", "try { steadyPictures(); } catch (e) {}")
        without("row", "try { stylesForAMouseAlone(); } catch (e) {}")
        without("table", "return !!d && !el.closest('summary');", "return false;")
        return js
    }

    static func style(_ css: String) -> String {
        var css = css
        func without(_ fault: String, _ old: String, _ new: String = "") {
            guard TestSwitch.duet(fault), css.contains(old) else { return }
            css = css.replacingOccurrences(of: old, with: new)
        }
        without("tops", "html { padding-top: var(--am-top, 0px) !important; padding-bottom: var(--am-bottom, 0px) !important; }",
                "body::before { content: \"\"; display: block; height: var(--am-top, 0px); } body::after { content: \"\"; display: block; height: var(--am-bottom, 0px); }")
        without("column", "#spectrum > .dragzone { pointer-events: none; }")
        without("column", "#spectrum .lanehint { touch-action: pan-y; }")
        without("empty", "#after:has(> #body[style*=\"hidden\"]) > :not(#reports), #after:has(> #body[style*=\"hidden\"]) ~ .expwrap { display: none !important; }")
        without("begin", "#p-intro #begin {\n      position: sticky;", "#p-intro #begin {\n      position: static;")
        return css
    }
}
