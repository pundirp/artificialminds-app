import UIKit
import XCTest

/// What the screen shows: the words and their places, read once, and the picture, where a place cannot tell.
extension FingerCase {
    // MARK: The parts of the screen

    var window: CGRect {
        if let knownWindow { return knownWindow }
        let w = app.windows.firstMatch.frame
        knownWindow = w
        return w
    }

    /// The part a reader reads: under the app's bar and the offline notice, over the tab bar or the screen's foot.
    var readable: CGRect {
        let w = window
        let inPage = app.readerLogo.exists
        let bar = inPage ? app.readerLogo : inFront(buttons("Menu"))
        // In an article the bar may have gone away while reading on; then the page has its room.
        var top = isInReach(bar) ? bar.frame.maxY : w.minY + 24
        if !inPage {
            // The notice stands between the bar and the list; at the largest text it scrolls with the list.
            let notice = inFront(app.buttons.matching(identifier: "offline-keep"))
            if isInReach(notice), notice.frame.minY < top + 60 { top = notice.frame.maxY }
        }
        let tabs = app.tabBars.firstMatch
        let foot = !inPage && tabs.exists && tabs.frame.minY > w.midY ? tabs.frame.minY : w.maxY - 30
        return CGRect(x: w.minX, y: top, width: w.width, height: max(1, foot - top))
    }

    /// The article's own part, clear of the rule under the bar and of the mark that shows how far one has scrolled: an
    /// empty page is empty there. On an iPad the list of contents can stand at the left.
    var pagePart: CGRect {
        let r = readable
        return CGRect(x: r.minX + (isPad ? r.width * 0.42 : 0), y: r.minY + 14, width: isPad ? r.width * 0.55 : r.width - 16, height: r.height - 24)
    }

    /// Of several things with one name (each tab has its own bar), the one a finger can reach.
    func inFront(_ all: XCUIElementQuery) -> XCUIElement {
        let first = all.firstMatch
        if isInReach(first) { return first }
        return all.allElementsBoundByIndex.first { $0.isHittable } ?? first
    }

    /// On the screen, and not covered.
    func isInReach(_ e: XCUIElement) -> Bool { e.exists && e.isHittable }

    /// The app's buttons with this name, as VoiceOver says it.
    func buttons(_ label: String) -> XCUIElementQuery { app.buttons.matching(NSPredicate(format: "label == %@", label)) }

    func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    // MARK: Words and places

    struct Seen {
        let type: XCUIElement.ElementType
        let label: String
        let id: String
        let frame: CGRect
        /// Where it stands in the tree: what is inside what.
        let path: [Int]
        let inPage: Bool
        let inList: Bool
        let inButton: Bool
        var middle: CGPoint { CGPoint(x: frame.midX, y: frame.midY) }
    }

    /// Everything the screen tells VoiceOver, read once. The test traces are left out.
    func everything() -> [Seen] {
        guard let snap = try? app.snapshot() else { return [] }
        var out: [Seen] = []
        func walk(_ s: XCUIElementSnapshot, _ path: [Int], page: Bool, list: Bool, button: Bool) {
            if s.identifier.contains("trace") { return }
            let t = s.elementType
            out.append(Seen(type: t, label: s.label, id: s.identifier, frame: s.frame, path: path, inPage: page, inList: list, inButton: button))
            for (i, c) in s.children.enumerated() {
                walk(c, path + [i], page: page || t == .webView, list: list || t == .scrollView || t == .collectionView || t == .table,
                     button: button || t == .button || t == .link)
            }
        }
        walk(snap, [], page: false, list: false, button: false)
        return out
    }

    /// The page in front, in reading order: the web view with the most in it (a spare one waits behind, almost empty).
    func pageItems() -> [Seen] {
        let all = everything()
        let webs = all.filter { $0.type == .webView && !$0.inPage }
        return webs.map { w in all.filter { $0.path.starts(with: w.path) } }.max { $0.count < $1.count } ?? []
    }

    /// The page's words that stand in the readable part now.
    func pageWordsInSight() -> [Seen] {
        let part = readable
        return pageItems().filter { $0.type == .staticText && $0.frame.height > 4 && part.contains($0.middle) }
    }

    /// Where the reader stands, without moving the page: the words the page has once that are nearest the middle of the
    /// screen. Where a picture fills the screen, or a paragraph longer than the screen, they can stand off it.
    func whereTheReaderStands(file: StaticString = #filePath, line: UInt = #line) -> Seen? {
        let items = pageItems().filter { $0.type == .staticText && $0.label.count > 3 && $0.frame.height > 4 }
        let times = Dictionary(items.map { ($0.label, 1) }, uniquingKeysWith: +)
        let middle = readable.midY
        func away(_ s: Seen) -> CGFloat { max(0, max(s.frame.minY - middle, middle - s.frame.maxY)) }
        let near = items.filter { times[$0.label] == 1 }.min { away($0) < away($1) }
        if near == nil { XCTFail("the page has no words", file: file, line: line) }
        return near
    }

    /// The page stands where it stood: the same words at the same height, within 40 points.
    func standsWhereItStood(_ mark: Seen, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        var now: CGFloat?
        let end = Date().addingTimeInterval(8)
        while Date() < end {
            now = pageItems().first { $0.type == .staticText && $0.label == mark.label }?.frame.minY
            if let now, abs(now - mark.frame.minY) <= 40 { break }
            usleep(300_000)
        }
        say("\(what): '\(mark.label.prefix(40))' stood at \(Int(mark.frame.minY)) and stands at \(now.map { "\(Int($0))" } ?? "nowhere")")
        guard let now else { return XCTFail("\(what): '\(mark.label.prefix(40))' is not on the page any more", file: file, line: line) }
        XCTAssertEqual(now, mark.frame.minY, accuracy: 40, "\(what): '\(mark.label.prefix(40))' stands at another height than it was left", file: file, line: line)
    }

    /// The width of the page's short lines by their words: it grows with the size of the letters.
    func lineWidths() -> [String: CGFloat] {
        let short = pageItems().filter { $0.type == .staticText && (4...30).contains($0.label.count) && $0.frame.width > 8 && $0.frame.height < 60 }
        let times = Dictionary(short.map { ($0.label, 1) }, uniquingKeysWith: +)
        return Dictionary(short.filter { times[$0.label] == 1 }.map { ($0.label, $0.frame.width) }, uniquingKeysWith: { a, _ in a })
    }

    /// How much wider the same lines are now: the middle one of all of them.
    func growth(_ before: [String: CGFloat], _ after: [String: CGFloat], file: StaticString = #filePath, line: UInt = #line) -> Double {
        let grown = before.compactMap { words, width in after[words].map { $0 / width } }.sorted()
        XCTAssertGreaterThanOrEqual(grown.count, 5, "enough short lines to compare", file: file, line: line)
        return grown.isEmpty ? 0 : Double(grown[grown.count / 2])
    }

    // MARK: The picture

    /// A small grey copy of a part of the screen.
    struct Look {
        var px: [UInt8]
        /// The share of points that are not the paper's shade. A blank page has almost none.
        var ink: Double {
            var count = [Int](repeating: 0, count: 256)
            for p in px { count[Int(p)] += 1 }
            let paper = count.indices.max { count[$0] < count[$1] } ?? 255
            return Double(px.filter { abs(Int($0) - paper) > 10 }.count) / Double(max(1, px.count))
        }
        /// The share of points that are another shade in the other picture.
        func differs(from o: Look) -> Double {
            guard px.count == o.px.count else { return 1 }
            var n = 0
            for i in px.indices where abs(Int(px[i]) - Int(o.px[i])) > 14 { n += 1 }
            return Double(n) / Double(max(1, px.count))
        }
    }
    /// Less than 1 point in 1,000 is anything but paper.
    static let blankInk = 0.001
    /// Less than 2 points in 1,000 changed: nothing moved.
    static let sameLook = 0.002

    /// The same from a picture taken earlier (`watching`).
    func look(_ part: CGRect, in shot: UIImage) -> Look { Look(px: grey(part, Int(part.width / 2), Int(part.height / 2), of: shot)) }

    /// A part of a picture taken earlier, one shade for each point of the screen, line by line.
    func points(_ part: CGRect, in shot: UIImage) -> [[UInt8]] {
        let w = Int(part.width), h = Int(part.height), px = grey(part, w, h, of: shot)
        return px.isEmpty ? [] : (0..<h).map { Array(px[($0 * w)..<(($0 + 1) * w)]) }
    }

    /// The runs of ink in a line of words from left to right, parted by `gap` points of paper: a row's number, then its title.
    func inkRuns(_ part: CGRect, gap: CGFloat = 8) -> [(from: CGFloat, to: CGFloat)] {
        let box = part.integral, rows = points(box, in: XCUIScreen.main.screenshot().image)
        var out: [(from: CGFloat, to: CGFloat)] = []
        for x in (rows.first?.indices ?? 0..<0) where rows.contains(where: { $0[x] < 170 }) {
            let at = box.minX + CGFloat(x)
            if let last = out.last, at - last.to < gap { out[out.count - 1].to = at } else { out.append((at, at)) }
        }
        return out
    }

    /// Where the title of a row starts, after its number when it has one. On an article's card both stand right of its drawing.
    func titleStart(_ f: CGRect, numbered: Bool, card: Bool = false) -> CGFloat {
        if card {
            let runs = inkRuns(CGRect(x: f.minX + 87, y: f.minY + 9, width: f.width - 93, height: f.height - 18), gap: 6), first = runs.first?.from ?? 0
            return (numbered ? runs.first { $0.from > first + 12 } : runs.first)?.from ?? -1       // the two figures of 11 stand 10 points apart
        }
        let runs = inkRuns(CGRect(x: f.minX, y: f.minY + 8, width: f.width, height: 26))
        return runs.count > (numbered ? 1 : 0) ? runs[numbered ? 1 : 0].from : -1
    }

    /// The darkest single pixel of a part of a picture taken earlier, 0 to 255: a trace too thin and too pale for `look`.
    func darkest(_ part: CGRect, in shot: UIImage) -> Int {
        let k = CGFloat(shot.cgImage?.width ?? 0) / max(1, window.width)
        let all = CGRect(x: part.minX * k, y: part.minY * k, width: part.width * k, height: part.height * k).integral
        return Int(grey(CGRect(x: all.minX / k, y: all.minY / k, width: all.width / k, height: all.height / k), Int(all.width), Int(all.height), of: shot).min() ?? 0)
    }

    /// A part of a picture taken earlier to its last pixel, for what is out of place by less than a point.
    func pixels(_ part: CGRect, in shot: UIImage) -> Look {
        let k = CGFloat(shot.cgImage?.width ?? 0) / max(1, window.width)
        return Look(px: grey(part, Int(part.width * k), Int(part.height * k), of: shot))
    }

    func look(_ part: CGRect) -> Look { Look(px: grey(part, Int(part.width / 2), Int(part.height / 2))) }

    /// The lines of a part of the screen from its top down, `k` for each point, each at a quarter of the width.
    func lines(_ part: CGRect, to k: CGFloat) -> [ArraySlice<UInt8>] {
        let w = Int(part.width / 4), h = Int((part.height * k).rounded()), px = grey(part, w, h)
        return px.isEmpty ? [] : (0..<h).map { px[($0 * w)..<(($0 + 1) * w)] }
    }

    /// A part of the screen in grey, `w` by `h`, line by line. The screen's own picture is asked for: a picture of the app
    /// makes the tool read the whole page first, a third of a second on a long article. On its side the screen's picture may lie
    /// turned, so there it is the app's.
    private func grey(_ part: CGRect, _ w: Int, _ h: Int, of kept: UIImage? = nil) -> [UInt8] {
        let shot = kept ?? (window.width < window.height ? XCUIScreen.main.screenshot() : app.screenshot()).image
        guard let cg = shot.cgImage else { return [] }
        let k = CGFloat(cg.width) / max(1, window.width)
        guard w > 0, h > 0, let cut = cg.cropping(to: CGRect(x: part.minX * k, y: part.minY * k, width: part.width * k, height: part.height * k)) else { return [] }
        var px = [UInt8](repeating: 0, count: w * h)
        guard let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(),
                                bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return [] }
        c.draw(cut, in: CGRect(x: 0, y: 0, width: w, height: h))
        return px
    }

    /// A part of the screen as the reader sees it, a point for a point, also when the device stands on its side. The
    /// app's own picture is cut off then (iOS 27.3), so this takes the screen's, which comes as the panel has it.
    func upright(_ part: CGRect) -> Look {
        guard let cg = XCUIScreen.main.screenshot().image.cgImage else { return Look(px: []) }
        let all = window, turned = (cg.width > cg.height) != (all.width > all.height), left = XCUIDevice.shared.orientation == .landscapeLeft
        let w = Int(part.width), h = Int(part.height), k = CGFloat(cg.width) / (turned ? all.height : all.width)
        let place = !turned ? part : left ? CGRect(x: all.height - part.maxY, y: part.minX, width: part.height, height: part.width)
            : CGRect(x: part.minY, y: all.width - part.maxX, width: part.height, height: part.width)
        let rw = turned ? h : w, rh = turned ? w : h
        guard w > 0, h > 0, let cut = cg.cropping(to: CGRect(x: place.minX * k, y: place.minY * k, width: place.width * k, height: place.height * k)) else { return Look(px: []) }
        var raw = [UInt8](repeating: 0, count: w * h)
        guard let c = CGContext(data: &raw, width: rw, height: rh, bitsPerComponent: 8, bytesPerRow: rw, space: CGColorSpaceCreateDeviceGray(),
                                bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return Look(px: []) }
        c.draw(cut, in: CGRect(x: 0, y: 0, width: rw, height: rh))
        guard turned else { return Look(px: raw) }
        var px = raw
        for y in 0..<h { for x in 0..<w { px[y * w + x] = left ? raw[x * rw + (h - 1 - y)] : raw[(w - 1 - x) * rw + y] } }
        return Look(px: px)
    }

    /// The picture once it stands still, or after `most` seconds: some pages have a drawing that never does.
    @discardableResult
    func settledLook(_ part: CGRect, most: Double = 4) -> Look {
        let end = Date().addingTimeInterval(most)
        var last = look(part)
        while Date() < end {
            usleep(120_000)
            let now = look(part)
            if now.differs(from: last) < Self.sameLook { return now }
            last = now
        }
        return last
    }

    // MARK: Layout

    /// The sheet round this list is one shade of paper beside the rows from the list's top to its foot, the rows go on to
    /// there, and under the list's foot there is no more of the sheet.
    func reachesItsFoot(_ list: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        let f = atRest(list), foot = f.maxY, dark = 225
        settledLook(window)
        let beside = upright(CGRect(x: f.minX - 6, y: f.minY, width: 2, height: f.height - 30)).px
        guard let paper = beside.first else { return XCTFail("\(what): no picture of it", file: file, line: line) }
        say("\(what): the list \(f) in \(window.size), paper \(paper)")
        if let at = beside.firstIndex(where: { abs(Int($0) - Int(paper)) > 5 }) {
            return XCTFail("\(what): the sheet is grey from \(Int(f.minY) + at / 2) on, and its foot is at \(Int(foot))", file: file, line: line)
        }
        XCTAssertGreaterThan(upright(CGRect(x: f.minX, y: foot - f.height / 5, width: f.width, height: f.height / 5)).ink, Self.blankInk,
                             "\(what): no row stands in the last fifth of its list", file: file, line: line)
        if foot + 8 < window.maxY {
            let under = upright(CGRect(x: f.midX - 1, y: foot + 5, width: 2, height: 2)).px.first ?? 255
            XCTAssertLessThan(Int(under), dark, "\(what): the sheet goes on under its list", file: file, line: line)
        }
    }

    /// Words, buttons and fields of the app's own screens that run off the sides of the window or lie over each other.
    func layoutFaults() -> (looked: Int, faults: [String]) {
        let w = window
        let kinds: Set<XCUIElement.ElementType> = [.button, .staticText, .textField, .searchField, .switch, .link]
        func says(_ i: Seen) -> String { "'\(i.label.prefix(40))' at \(Int(i.frame.minX)) to \(Int(i.frame.maxX)), \(Int(i.frame.minY)) to \(Int(i.frame.maxY))" }
        let shown = everything().filter { kinds.contains($0.type) && !$0.inPage && $0.frame.width > 2 && $0.frame.height > 2 && $0.frame.intersects(w)
            && !($0.label.isEmpty && $0.id.isEmpty) }
        var bad = shown.filter { $0.frame.maxX > w.maxX + 2 || $0.frame.minX < w.minX - 2 }.map { "off the side: " + says($0) }
        for (a, x) in shown.enumerated() {
            for y in shown.dropFirst(a + 1) {
                // Words inside a button belong to it, and the bars float over a list on purpose.
                if x.path.starts(with: y.path) || y.path.starts(with: x.path) || x.inButton || y.inButton || x.inList != y.inList { continue }
                // The system's tab bar reports each tab a little wider than it is drawn.
                if Self.tabs.contains(x.label), Self.tabs.contains(y.label) { continue }
                let fx = x.frame.insetBy(dx: 2, dy: 2), fy = y.frame.insetBy(dx: 2, dy: 2)
                guard fx.intersects(fy) else { continue }
                let c = fx.intersection(fy)
                if c.width * c.height > 0.12 * min(fx.width * fx.height, fy.width * fy.height) { bad.append("over each other: " + says(x) + " and " + says(y)) }
            }
        }
        return (shown.count, bad)
    }
}
