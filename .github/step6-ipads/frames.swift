// Step 6 tester ipads: reads a screen recording made by `xcrun simctl io <id> recordVideo` and lines its frames up
// with the test's marks (wall-clock times printed by the test as "mark <name> wall=<epoch>").
// Usage: frames <video.mp4> <recording start, epoch seconds> <marks file: "name epoch" per line> <out dir> <tag>
//        <offsets, comma separated seconds after each mark> <max marks with saved frames> <window seconds>
// Prints, per mark, every frame inside [mark, mark + window] as one line (time after the mark, mean luma, dark share,
// white share) and saves the frames nearest each offset, plus every mostly dark frame (capped), as PNG files named
// <seq>__vid-<tag>__<mark>+<t>s.png for the publish script.
import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
guard a.count >= 9 else { print("S6IVID usage error"); exit(1) }
let video = URL(fileURLWithPath: a[1])
let recStart = Double(a[2]) ?? 0
let marksText = (try? String(contentsOfFile: a[3], encoding: .utf8)) ?? ""
let outDir = URL(fileURLWithPath: a[4])
let tag = a[5]
let offsets = a[6].split(separator: ",").compactMap { Double($0) }
let maxMarks = Int(a[7]) ?? 5
let window = Double(a[8]) ?? 2.5
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)


let asset = AVURLAsset(url: video)
guard let track = try? await asset.loadTracks(withMediaType: .video).first else { print("S6IVID \(tag) cannot open \(video.path)"); exit(0) }

var marks: [(String, Double)] = []
for line in marksText.split(separator: "\n") {
    let p = line.split(separator: " ")
    if p.count >= 2, let w = Double(p[1]) { marks.append((String(p[0]), w)) }
}

/// Reads every frame; `pick` returns a file name for the frames to save.
func pass(_ pick: (Int, Double) -> String?, stats: (Int, Double, Double, Double, Double) -> Void) {
    guard let reader = try? AVAssetReader(asset: asset) else { return }
    let out = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
    out.alwaysCopiesSampleData = false
    reader.add(out)
    reader.startReading()
    var idx = 0
    while let sb = out.copyNextSampleBuffer() {
        guard let pb = CMSampleBufferGetImageBuffer(sb) else { continue }
        let t = CMSampleBufferGetPresentationTimeStamp(sb).seconds
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb), bpr = CVPixelBufferGetBytesPerRow(pb)
        if let base = CVPixelBufferGetBaseAddress(pb) {
            let p = base.assumingMemoryBound(to: UInt8.self)
            var sum = 0.0, dark = 0, white = 0, n = 0
            let step = max(4, w / 64)
            var y = 0
            while y < h {
                var x = 0
                while x < w {
                    let i = y * bpr + x * 4
                    let b = Double(p[i]), g = Double(p[i + 1]), r = Double(p[i + 2])
                    let l = 0.299 * r + 0.587 * g + 0.114 * b
                    sum += l; n += 1
                    if l < 40 { dark += 1 }
                    if min(r, g, b) > 238 { white += 1 }
                    x += step
                }
                y += step
            }
            stats(idx, t, sum / Double(max(n, 1)), Double(dark) / Double(max(n, 1)), Double(white) / Double(max(n, 1)))
            if let name = pick(idx, t) {
                let data = Data(bytes: base, count: bpr * h)
                if let prov = CGDataProvider(data: data as CFData),
                   let img = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: bpr, space: CGColorSpaceCreateDeviceRGB(),
                                     bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                                     provider: prov, decode: nil, shouldInterpolate: false, intent: .defaultIntent) {
                    let url = outDir.appendingPathComponent(name + ".png")
                    if let d = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) {
                        CGImageDestinationAddImage(d, img, nil)
                        CGImageDestinationFinalize(d)
                    }
                }
            }
        }
        CVPixelBufferUnlockBaseAddress(pb, .readOnly)
        idx += 1
    }
}

struct Frame { var t: Double; var luma: Double; var dark: Double; var white: Double }
var frames: [Frame] = []
pass({ _, _ in nil }, stats: { _, t, l, d, w in frames.append(Frame(t: t, luma: l, dark: d, white: w)) })
print("S6IVID \(tag) frames \(frames.count) duration \(String(format: "%.2f", frames.last?.t ?? 0)) marks \(marks.count)")

var toSave: [Int: String] = [:]
var seq = 9000
var darkSaved = 0
var marksSeen = 0
for (name, mw) in marks {
    let idxs = frames.indices.filter { recStart + frames[$0].t >= mw - 0.05 && recStart + frames[$0].t <= mw + window }
    if idxs.isEmpty { continue }
    marksSeen += 1
    let mi = marksSeen - 1
    var maxBlank = 0.0, blankStart: Double? = nil, darkN = 0
    var lines: [String] = []
    for (k, i) in idxs.enumerated() {
        let f = frames[i]
        let rel = recStart + f.t - mw
        let flag = f.dark > 0.5 ? " DARK" : (f.white > 0.97 ? " BLANK" : "")
        lines.append(String(format: "%+.3f luma %.0f dark %.2f white %.2f%@", rel, f.luma, f.dark, f.white, flag))
        if f.white > 0.97 {
            if blankStart == nil { blankStart = rel }
            let next = k + 1 < idxs.count ? recStart + frames[idxs[k + 1]].t - mw : rel + 1.0 / 60
            maxBlank = max(maxBlank, next - (blankStart ?? rel))
        } else { blankStart = nil }
        if f.dark > 0.5 {
            darkN += 1
            if darkSaved < 30 { darkSaved += 1; seq += 1; toSave[i] = String(format: "%04d__vid-%@__%@-DARK%+.2fs", seq, tag, name, rel) }
        }
    }
    print("S6IVID \(tag) mark \(name) frames \(idxs.count) darkFrames \(darkN) longestBlank \(String(format: "%.3f", maxBlank)) s")
    for l in lines.prefix(160) { print("S6IVID \(tag) \(name) \(l)") }
    if mi < maxMarks {
        // Every frame where the picture changes (white share or brightness), up to 12 per mark.
        var prevW = frames[idxs[0]].white, prevL = frames[idxs[0]].luma, changeSaved = 0
        for i in idxs {
            let f = frames[i]
            if (abs(f.white - prevW) > 0.06 || abs(f.luma - prevL) > 5) && changeSaved < 12 && toSave[i] == nil {
                changeSaved += 1; seq += 1
                toSave[i] = String(format: "%04d__vid-%@__%@-chg%+.3fs", seq, tag, name, recStart + f.t - mw)
                prevW = f.white; prevL = f.luma
            }
        }
        for o in offsets {
            if let i = idxs.min(by: { abs(recStart + frames[$0].t - mw - o) < abs(recStart + frames[$1].t - mw - o) }), toSave[i] == nil {
                seq += 1
                toSave[i] = String(format: "%04d__vid-%@__%@%+.2fs", seq, tag, name, recStart + frames[i].t - mw)
            }
        }
    }
}
print("S6IVID \(tag) saving \(toSave.count) frames")
if !toSave.isEmpty { pass({ i, _ in toSave[i] }, stats: { _, _, _, _, _ in }) }
