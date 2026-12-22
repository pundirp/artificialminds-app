// Verifier's film reader. The simulator's own screen film (simctl io recordVideo) is read frame by frame at full size.
// Each frame is set against the one before in 8 x 12 tiles of the page's part of the screen. A tile that changed is
// tried at every vertical shift of -14...14 pixels. When most changed tiles that hold something agree on one shift that
// explains the change, the page MOVED by it. When most changed with no common shift, the scene changed.
// Usage: film CLIP NAME POINTS_HIGH REC_START_EPOCH FROM_EPOCH TO_EPOCH PNG_FOLDER   (0 0 = the whole film)
import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
let name = a[2], high = Double(a[3])!, rec = Double(a[4])!, from = Double(a[5])!, to = Double(a[6])!, folder = a[7]
let asset = AVURLAsset(url: URL(fileURLWithPath: a[1]))
let done = DispatchSemaphore(value: 0)
nonisolated(unsafe) var found: AVAssetTrack?
Task.detached { found = try? await asset.loadTracks(withMediaType: .video).first; done.signal() }
done.wait()
guard let track = found, let reader = try? AVAssetReader(asset: asset) else { print("VS|\(name)|NO FILM"); exit(1) }
let out = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange])
reader.add(out); reader.startReading()

let R = 14
var prev: [UInt8] = [], cur: [UInt8] = [], w = 0, h = 0, frames = 0, seen = 0, first = 0.0, last = 0.0
var events: [(t: Double, kind: String, pt: Double, share: Double)] = []
var flats: [(Double, Double)] = [], flatFrom: Double?, textured = false, savedFlats = 0

func save(_ file: String) {
    var c = cur
    guard let x = CGContext(data: &c, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0),
          let im = x.makeImage(), let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: folder + "/" + file) as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(d, im, [kCGImageDestinationLossyCompressionQuality: 0.4] as CFDictionary); CGImageDestinationFinalize(d)
}

while let s = out.copyNextSampleBuffer() {
    guard let b = CMSampleBufferGetImageBuffer(s) else { continue }
    let pts = CMSampleBufferGetPresentationTimeStamp(s).seconds
    if frames == 0 { first = pts }
    frames += 1
    let t = pts - first
    CVPixelBufferLockBaseAddress(b, .readOnly)
    w = CVPixelBufferGetWidthOfPlane(b, 0); h = CVPixelBufferGetHeightOfPlane(b, 0)
    let stride0 = CVPixelBufferGetBytesPerRowOfPlane(b, 0), base = CVPixelBufferGetBaseAddressOfPlane(b, 0)!
    if cur.count != w * h { cur = [UInt8](repeating: 0, count: w * h) }   // the swap below hands back the older frame's room
    for y in 0..<h { cur.withUnsafeMutableBytes { _ = memcpy($0.baseAddress! + y * w, base + y * stride0, w) } }
    CVPixelBufferUnlockBaseAddress(b, .readOnly)
    let inside = from == 0 || (rec + t >= from && rec + t <= to)
    if inside {
        last = t; seen += 1
        let y0 = h * 20 / 100, y1 = h * 88 / 100, x0 = w * 3 / 100, x1 = w * 95 / 100
        let tw = (x1 - x0) / 8, th = (y1 - y0) / 12
        var full = 0, changed = 0, votes: [Int: Int] = [:]
        cur.withUnsafeBufferPointer { c in
            // Is there anything on the page's part of the screen?
            var lo = 255, hi = 0
            for y in stride(from: y0, to: y1, by: 3) { for x in stride(from: x0, to: x1, by: 3) { let v = Int(c[y * w + x]); lo = min(lo, v); hi = max(hi, v) } }
            let flat = hi - lo < 16
            if flat { if flatFrom == nil { flatFrom = t; if textured && savedFlats < 4 { savedFlats += 1; save("\(name)-flat\(savedFlats).jpg") } } }
            else { if let f = flatFrom { if textured { flats.append((f, t)) }; flatFrom = nil }; textured = true }
            guard prev.count == cur.count else { return }
            prev.withUnsafeBufferPointer { p in
                for r in 0..<12 { for k in 0..<8 {
                    let ys = y0 + r * th, xs = x0 + k * tw
                    var tlo = 255, thi = 0, d0 = 0, n = 0
                    for y in Swift.stride(from: ys, to: ys + th, by: 2) { for x in Swift.stride(from: xs, to: xs + tw, by: 2) {
                        let v: Int = Int(c[y * w + x])
                        let was: Int = Int(p[y * w + x])
                        tlo = min(tlo, v); thi = max(thi, v); d0 += abs(v - was); n += 1
                    } }
                    guard thi - tlo > 60 else { continue }   // nothing to see a move by
                    full += 1
                    guard Double(d0) / Double(n) > 0.8 else { continue }
                    changed += 1
                    var best = d0, at = 0
                    for m in -R...R where m != 0 {
                        var d = 0
                        for y in Swift.stride(from: ys, to: ys + th, by: 2) { for x in Swift.stride(from: xs, to: xs + tw, by: 2) {
                            let new: Int = Int(c[y * w + x])
                            let was: Int = Int(p[(y - m) * w + x])
                            d += abs(new - was)
                        } }
                        if d < best { best = d; at = m }
                    }
                    if at != 0 && Double(best) < 0.5 * Double(d0) { votes[at, default: 0] += 1 }
                } }
            }
        }
        if full > 0, prev.count == cur.count {
            let top = votes.max { $0.value < $1.value }
            if let top, top.value >= 3, Double(top.value) >= 0.5 * Double(changed) {
                events.append((t, "move", Double(top.key) * high / Double(h), Double(top.value) / Double(full)))
            } else if Double(changed) > 0.5 * Double(full) { events.append((t, "scene", 0, Double(changed) / Double(full))) }
        }
    }
    swap(&prev, &cur)
}
if let f = flatFrom, textured { flats.append((f, last)) }
func n(_ x: Double) -> String { String(format: "%.2f", x) }
let start: Double = from == 0 ? 0 : from - rec
let settle: Double = events.last { $0.kind == "scene" || abs($0.pt) > 3 }?.t ?? 0
let after = events.filter { $0.t > settle && $0.kind == "move" }
var moves: [String] = []
for e in after { moves.append(n(e.t - start) + "s " + n(e.pt) + "pt share " + n(e.share)) }
let small: Int = events.filter { $0.kind == "move" && abs($0.pt) <= 3 }.count
var scenes: [String] = []
for e in events.filter({ $0.kind == "scene" }).suffix(12) { scenes.append(n(e.t - start)) }
var blank: [String] = []
for f in flats { blank.append(n(f.0 - start) + "s for " + n(f.1 - f.0) + "s") }
let head: String = "VS|\(name)|"
print(head + "film \(w)x\(h) frames \(frames) in window \(seen), last at " + n(last - start) + " s|last scene change at " + n(settle - start) + " s")
print(head + "MOVES AFTER IT \(after.count): " + moves.joined(separator: ", "))
print(head + "small moves in whole window \(small), scenes " + scenes.joined(separator: " "))
print(head + "flat page after something was drawn: " + (blank.isEmpty ? "none" : blank.joined(separator: ", ")))
