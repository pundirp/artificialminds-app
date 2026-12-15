import XCTest

/// Step 4 tester "duo": measurements of a screenshot, made on the runner and written as text (the job log carries
/// them): the paper colour, how much of the screen is ink, where the ink is, red ink, and a coarse map of the screen.
struct S4Pixels {
    let w: Int
    let h: Int
    let bytes: [UInt8]
    /// Pixels per point of the screenshot.
    let ppp: CGFloat

    init?(_ shotImage: UIImage) {
        // Redrawn with its orientation applied, so that a turned screen is measured the way it looks.
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = shotImage.scale
        let img = UIGraphicsImageRenderer(size: shotImage.size, format: fmt).image { _ in shotImage.draw(at: .zero) }
        guard let cg = img.cgImage else { return nil }
        let w = cg.width, h = cg.height
        var b = [UInt8](repeating: 0, count: w * h * 4)
        let ok: Bool = b.withUnsafeMutableBytes { buf -> Bool in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard ok else { return nil }
        self.w = w; self.h = h; self.bytes = b
        self.ppp = img.size.width > 0 ? CGFloat(w) / img.size.width : 1
    }

    func rgb(_ x: Int, _ y: Int) -> (Int, Int, Int) {
        let i = (y * w + x) * 4
        return (Int(bytes[i]), Int(bytes[i + 1]), Int(bytes[i + 2]))
    }

    /// The most common colour (in steps of 8) of a sample of the region: the paper.
    @_optimize(speed)
    func paper(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, step: Int) -> (Int, Int, Int) {
        var counts: [Int: Int] = [:]
        var y = y0
        while y < y1 {
            var x = x0
            while x < x1 {
                let (r, g, b) = rgb(x, y)
                let k = ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3)
                counts[k, default: 0] += 1
                x += step * 2
            }
            y += step * 2
        }
        let k = counts.max { $0.value < $1.value }?.key ?? 0
        return (((k >> 10) & 31) << 3 + 4, ((k >> 5) & 31) << 3 + 4, (k & 31) << 3 + 4)
    }

    /// Ink fraction, red fraction, mean luma and the bounding box of the ink (in points) of a region given in points,
    /// with a coarse map (cols wide) when cols > 0.
    @_optimize(speed)
    func describe(_ rectPt: CGRect?, cols: Int) -> String {
        let r = rectPt ?? CGRect(x: 0, y: 0, width: CGFloat(w) / ppp, height: CGFloat(h) / ppp)
        let x0 = max(0, Int(r.minX * ppp)), y0 = max(0, Int(r.minY * ppp))
        let x1 = min(w, Int(r.maxX * ppp)), y1 = min(h, Int(r.maxY * ppp))
        guard x1 > x0 + 4, y1 > y0 + 4 else { return "empty region \(r)" }
        let area = (x1 - x0) * (y1 - y0)
        let step = max(1, Int((Double(area) / 40_000).squareRoot()))
        let p = paper(x0, y0, x1, y1, step: step)
        let gc = max(1, cols)
        let cw = max(1, (x1 - x0) / gc)
        let gr = max(1, (y1 - y0) / cw)
        var ink = [Int](repeating: 0, count: gc * gr), red = [Int](repeating: 0, count: gc * gr), tot = [Int](repeating: 0, count: gc * gr)
        var nInk = 0, nRed = 0, n = 0, luma = 0
        var bx0 = Int.max, by0 = Int.max, bx1 = -1, by1 = -1
        var y = y0
        while y < y1 {
            var x = x0
            while x < x1 {
                let (cr, cg2, cb) = rgb(x, y)
                n += 1
                luma += (cr * 3 + cg2 * 6 + cb) / 10
                let d = abs(cr - p.0) + abs(cg2 - p.1) + abs(cb - p.2)
                let cell = min(gr - 1, (y - y0) / cw) * gc + min(gc - 1, (x - x0) / cw)
                tot[cell] += 1
                if d > 60 {
                    nInk += 1; ink[cell] += 1
                    if cr > 150 && cg2 < 110 && cb < 110 { nRed += 1; red[cell] += 1 }
                    if x < bx0 { bx0 = x }; if x > bx1 { bx1 = x }
                    if y < by0 { by0 = y }; if y > by1 { by1 = y }
                }
                x += step
            }
            y += step
        }
        var s = String(format: "region %.0f,%.0f %.0fx%.0f pt | paper rgb(%d,%d,%d) | ink %.1f%% | red %.2f%% | mean luma %d", r.minX, r.minY, r.width, r.height, p.0, p.1, p.2, 100 * Double(nInk) / Double(max(1, n)), 100 * Double(nRed) / Double(max(1, n)), luma / max(1, n))
        if bx1 >= 0 {
            s += String(format: " | ink box %.0f,%.0f to %.0f,%.0f pt", CGFloat(bx0) / ppp, CGFloat(by0) / ppp, CGFloat(bx1) / ppp, CGFloat(by1) / ppp)
        } else { s += " | no ink" }
        if cols > 0 {
            var lines: [String] = []
            for row in 0..<gr {
                var l = ""
                for c in 0..<gc {
                    let i = row * gc + c
                    let f = tot[i] > 0 ? Double(ink[i]) / Double(tot[i]) : 0
                    let rf = ink[i] > 0 ? Double(red[i]) / Double(ink[i]) : 0
                    var ch: Character = " "
                    if f >= 0.45 { ch = "#" } else if f >= 0.2 { ch = "+" } else if f >= 0.06 { ch = "-" } else if f >= 0.01 { ch = "." }
                    if f >= 0.01 && rf > 0.3 { ch = f >= 0.2 ? "R" : "r" }
                    l.append(ch)
                }
                lines.append("|" + l + "|")
            }
            s += "\n" + lines.joined(separator: "\n")
        }
        return s
    }
}

extension Step4DuoBase {
    /// A fresh screenshot of the main screen, measured: the whole screen with a map, then each named region.
    @discardableResult
    func look(_ label: String, regions: [(String, CGRect)] = [], cols: Int = 30) -> String {
        let img = XCUIScreen.main.screenshot().image
        guard let px = S4Pixels(img) else { note(label + "-look", "no pixels"); return "" }
        var s = "image \(img.size) scale \(img.scale) pixels \(px.w)x\(px.h)\n" + px.describe(nil, cols: cols)
        for (n, r) in regions { s += "\n[\(n)] " + px.describe(r, cols: 0) }
        note(label + "-look", s)
        return s
    }

    /// The same for a region only, with its own map.
    @discardableResult
    func lookRegion(_ label: String, _ r: CGRect, cols: Int = 24) -> String {
        let img = XCUIScreen.main.screenshot().image
        guard let px = S4Pixels(img) else { return "" }
        let s = px.describe(r, cols: cols)
        note(label + "-region", s)
        return s
    }

    /// Figure 9: the image's frame against the window, and what its pixels hold (the pen drawing is dark lines on paper).
    func fig9Pixels(_ label: String) {
        let web = app.webViews.firstMatch
        let img = web.images.matching(NSPredicate(format: "label BEGINSWITH %@", "A pen drawing of two loops")).firstMatch
        let win = app.windows.firstMatch.frame
        guard img.exists else { note(label + "-fig9px", "no image with the alt text; window \(win)"); return }
        let f = img.frame
        let vis = f.intersection(win)
        var s = "image frame \(f) window \(win) | wider than window: \(f.width > win.width + 1) | left edge \(f.minX) right edge \(f.maxX) | aspect \(f.height > 0 ? f.width / f.height : 0)"
        s += "\nalt: \(img.label.prefix(160))"
        if !vis.isNull && vis.height > 20 { s += "\n" + lookRegion(label + "-fig9", vis, cols: 24) }
        note(label + "-fig9px", s)
    }
}
