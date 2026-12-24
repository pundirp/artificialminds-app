// Measures, on this Mac, how far the page in a film moves up or down between frames, so that a film of the About page
// need never leave the job. Usage: shift FILM OUT_PREFIX. Writes OUT_PREFIX.csv (time, shift in pixels against the last
// frame, how unlike the last frame it is with and without that shift) and OUT_PREFIX-slit.jpg: from each frame only a strip
// 8 points wide at the left edge of the text, side by side in time. No word can be read in it.
import AVFoundation
import CoreGraphics
import Foundation
import ImageIO

let a = CommandLine.arguments
guard a.count == 3 else { exit(2) }
let asset = AVURLAsset(url: URL(fileURLWithPath: a[1]))
guard let track = asset.tracks(withMediaType: .video).first, let reader = try? AVAssetReader(asset: asset) else { print("DUET film: cannot be read"); exit(3) }
let output = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)])
output.alwaysCopiesSampleData = false
reader.add(output)
guard reader.startReading() else { print("DUET film: cannot be started"); exit(3) }

struct Frame { var t: Double; var rows: [Float]; var strip: [UInt8] }
let bins = 40
var W = 0, H = 0, y0 = 0, y1 = 0, scale = 2, stripW = 16, stripX = 0, sy0 = 0, sy1 = 0
var frames: [Frame] = []
while let s = output.copyNextSampleBuffer() {
    guard let px = CMSampleBufferGetImageBuffer(s) else { continue }
    CVPixelBufferLockBaseAddress(px, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(px, .readOnly) }
    let w = CVPixelBufferGetWidth(px), h = CVPixelBufferGetHeight(px), line = CVPixelBufferGetBytesPerRow(px)
    let base = CVPixelBufferGetBaseAddress(px)!.assumingMemoryBound(to: UInt8.self)
    if W == 0 {
        W = w; H = h
        scale = w >= 1000 ? 3 : 2                     // iPhone SE and iPads have 2 pixels to a point, the other iPhones 3
        if w >= 1400 { scale = 2 }
        y0 = Int(Double(h) * 0.16); y1 = Int(Double(h) * 0.86)
        stripW = 8 * scale; stripX = 22 * scale
        sy0 = Int(Double(h) * 0.16); sy1 = min(h, sy0 + 260 * scale)
    }
    var rows = [Float](repeating: 0, count: (y1 - y0) * bins)
    let step = max(1, w / bins / 8)
    for y in y0..<y1 {
        let p = base + y * line
        for b in 0..<bins {
            var sum = 0, n = 0, x = b * w / bins
            let end = (b + 1) * w / bins
            while x < end { sum += Int(p[x * 4 + 1]); n += 1; x += step }
            rows[(y - y0) * bins + b] = Float(sum) / Float(max(n, 1))
        }
    }
    var strip = [UInt8](repeating: 255, count: (sy1 - sy0) * stripW)
    for y in sy0..<sy1 { for x in 0..<stripW { strip[(y - sy0) * stripW + x] = base[y * line + (stripX + x) * 4 + 1] } }
    frames.append(Frame(t: CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(s)), rows: rows, strip: strip))
}
guard let last = frames.last, frames.count > 2 else { print("DUET film: \(frames.count) frames"); exit(4) }
let n = y1 - y0, reach = 12
func unlike(_ f: [Float], _ g: [Float], _ s: Int) -> Float {      // f moved by s rows against g
    var sum: Float = 0, count = 0, y = reach
    while y < n - reach {
        for b in 0..<bins { sum += abs(f[(y + s) * bins + b] - g[y * bins + b]) }
        count += bins; y += 1
    }
    return sum / Float(max(count, 1))
}
var csv = "seconds,shift_px,unlike_at_shift,unlike_at_0\n", before = -1, moves: [String] = []
var kept: [Frame] = []
for f in frames {
    var best = 0, low = unlike(f.rows, last.rows, 0)
    let zero = low
    if zero > 0.05 { for s in -reach...reach where s != 0 { let u = unlike(f.rows, last.rows, s); if u < low { low = u; best = s } } }
    csv += String(format: "%.3f,%d,%.3f,%.3f\n", f.t, best, low, zero)
    if low < 1.5 {                                                   // the page as it ends up, moved or not
        kept.append(f)
        if best != before { moves.append(String(format: "%.2f s: %d px", f.t, best)); before = best }
    }
}
try? csv.write(toFile: a[2] + ".csv", atomically: true, encoding: .utf8)
print("DUET film: \(frames.count) frames, \(W)x\(H), \(scale) px to a point; place against the last frame: " + moves.prefix(60).joined(separator: "; "))

// The strips: every frame of the first seconds the page stands, at most 220 of them.
let shown = Array(kept.prefix(220)), sh = sy1 - sy0
if !shown.isEmpty {
    let gap = 2, iw = shown.count * (stripW / 2 + gap)               // half of each strip's width: 4 points
    var px = [UInt8](repeating: 255, count: iw * sh)
    for (i, f) in shown.enumerated() { for y in 0..<sh { for x in 0..<(stripW / 2) { px[y * iw + i * (stripW / 2 + gap) + x] = f.strip[y * stripW + x] } } }
    if let provider = CGDataProvider(data: Data(px) as CFData),
       let img = CGImage(width: iw, height: sh, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: iw, space: CGColorSpaceCreateDeviceGray(),
                         bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
       let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: a[2] + "-slit.jpg") as CFURL, "public.jpeg" as CFString, 1, nil) {
        CGImageDestinationAddImage(dest, img, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
        CGImageDestinationFinalize(dest)
    }
}
