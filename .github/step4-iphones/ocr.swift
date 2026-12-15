// Step 4 tester iphones: reads each screenshot on the runner and prints what is on it, for the job's log.
// For each PNG: ink in bands of the screen (how much is drawn, from the top), the share of near-white and of red
// and of yellow (a highlight) pixels, and every line of text that Apple's Vision finds, with its place in thousandths of the screen
// (y from the top, x from the left, width x height). Usage: ocr <png>...
import Foundation
import Vision
import ImageIO
import CoreGraphics

func stats(_ img: CGImage) -> String {
    let gw = 60, gh = 120
    var buf = [UInt8](repeating: 0, count: gw * gh * 4)
    guard let ctx = CGContext(data: &buf, width: gw, height: gh, bitsPerComponent: 8, bytesPerRow: gw * 4,
                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return "no stats" }
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: gw, height: gh))
    var bands = [Int](repeating: 0, count: 10)
    var white = 0, red = 0, dark = 0, yellow = 0
    for y in 0..<gh {
        for x in 0..<gw {
            let i = (y * gw + x) * 4
            let r = Int(buf[i]), g = Int(buf[i + 1]), b = Int(buf[i + 2])
            let lum = (r * 299 + g * 587 + b * 114) / 1000
            if lum < 170 { bands[y * 10 / gh] += 1 }
            if r > 245 && g > 245 && b > 245 { white += 1 }
            if r > 150 && g < 90 && b < 90 { red += 1 }
            if lum < 60 { dark += 1 }
            if r > 200 && g > 170 && b < 150 && r - b > 70 { yellow += 1 }
        }
    }
    let per = gw * gh / 10
    let inkBands = bands.map { String(format: "%02d", min(99, $0 * 100 / per)) }.joined(separator: " ")
    let total = gw * gh
    return "ink% by tenth from the top: \(inkBands) | white \(white * 100 / total)% red \(red * 1000 / total)permille dark \(dark * 100 / total)% yellow \(yellow * 1000 / total)permille"
}

/// A small grey copy of the picture (24 x 48), for telling which earlier screenshot a picture looks like.
func thumb(_ img: CGImage) -> [UInt8] {
    let gw = 24, gh = 48
    var buf = [UInt8](repeating: 0, count: gw * gh)
    guard let ctx = CGContext(data: &buf, width: gw, height: gh, bitsPerComponent: 8, bytesPerRow: gw,
                              space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return buf }
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: gw, height: gh))
    return buf
}

var seen: [(String, [UInt8], Int)] = []

for path in CommandLine.arguments.dropFirst() {
    let name = (path as NSString).lastPathComponent
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("@@ \(name): unreadable"); continue }
    print("@@ \(name) \(img.width)x\(img.height) | \(stats(img))")
    let t = thumb(img)
    let near = seen.filter { $0.2 == img.width }.map { s -> (String, Int) in
        var d = 0
        for i in 0..<t.count { d += abs(Int(t[i]) - Int(s.1[i])) }
        return (s.0, d / t.count)
    }.sorted { $0.1 < $1.1 }.prefix(3)
    if !near.isEmpty { print("   looks like: " + near.map { "\($0.0) (\($0.1))" }.joined(separator: ", ")) }
    seen.append((String(name.prefix(60)), t, img.width))
    // On a virtual Mac the accurate reader can fail ("nilError"): the CPU alone, then the fast reader, then revision 1.
    var results: [VNRecognizedTextObservation] = []
    var errors: [String] = []
    let tries: [(VNRequestTextRecognitionLevel, Int?)] = [(.accurate, nil), (.fast, nil), (.fast, VNRecognizeTextRequestRevision1)]
    for (level, rev) in tries {
        let req = VNRecognizeTextRequest()
        req.recognitionLevel = level
        req.usesLanguageCorrection = false
        req.usesCPUOnly = true
        if let r = rev { req.revision = r }
        let handler = VNImageRequestHandler(cgImage: img, options: [:])
        do { try handler.perform([req]); results = req.results ?? []; break } catch { errors.append("\(level.rawValue)/\(rev ?? 0): \(error)") }
    }
    if results.isEmpty && !errors.isEmpty { print("   ocr failed: " + errors.joined(separator: "; ")); continue }
    var lines: [(Int, Int, String)] = []
    for o in results {
        guard let c = o.topCandidates(1).first else { continue }
        let b = o.boundingBox
        let y = Int((1 - b.maxY) * 1000), x = Int(b.minX * 1000)
        lines.append((y, x, String(format: "   [%03d %03d %03dx%03d] ", y, x, Int(b.width * 1000), Int(b.height * 1000)) + c.string))
    }
    lines.sort { ($0.0 / 8, $0.1) < ($1.0 / 8, $1.1) }
    for l in lines { print(l.2) }
}
