// Step 6 shell fixer (temporary, after the step 6 tester's frames.swift): reads a simulator screen video and, for each
// mark a test printed (`S6SHELL|mark|<epoch>|<label>`), counts the blank frames after it. Blank: 97 percent of the
// pixels or more brighter than 235 of 255 (the tester's measure). The video's frames come only when the screen changes,
// so the screen is also sampled at a fixed 60 per second (the frame on screen at each tick) and the longest run of blank
// ticks is the figure judged. Saves every clearly different frame of a mark's window as a PNG.
// Usage: frames VIDEO START_EPOCH MARKS_FILE OUT_DIR WINDOW_SECONDS [GATE_SECONDS]
// The gate judges marks named f1-after-* over their first GATE_SECONDS (default 3): the hand-over from the search to the
// reader's cover. Later frames (the reader's own lift from its cover to the page) are printed for the record.
import Foundation
import AVFoundation
import CoreImage
import CoreVideo
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
guard a.count >= 6 else { print("S6SF usage"); exit(1) }
let start = Double(a[2].trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
let outDir = a[4]
let window = Double(a[5]) ?? 8
let gate = a.count > 6 ? (Double(a[6]) ?? 3) : 3

struct Mark { let t: Double; let label: String }
var marks: [Mark] = []
for line in ((try? String(contentsOfFile: a[3], encoding: .utf8)) ?? "").split(separator: "\n") {
    let p = line.split(separator: "|").map(String.init)
    guard p.count >= 2, let e = Double(p[0]) else { continue }
    marks.append(Mark(t: e - start, label: p[1]))
}

struct F { let pts: Double; let white: Double; let dark: Double }

func stats(_ pb: CVPixelBuffer) -> (Double, Double, [Double]) {
    CVPixelBufferLockBaseAddress(pb, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
    guard let raw = CVPixelBufferGetBaseAddress(pb) else { return (0, 0, []) }
    let base = raw.assumingMemoryBound(to: UInt8.self)
    let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb), bpr = CVPixelBufferGetBytesPerRow(pb)
    let sx = max(1, w / 120), sy = max(1, h / 240)
    let gw = 12, gh = 24
    var cell = [Double](repeating: 0, count: gw * gh), cellN = [Double](repeating: 0, count: gw * gh)
    var n = 0.0, wh = 0.0, dk = 0.0
    var y = 0
    while y < h {
        var x = 0
        while x < w {
            let p = base + y * bpr + x * 4
            let l = 0.299 * Double(p[2]) + 0.587 * Double(p[1]) + 0.114 * Double(p[0])
            n += 1
            if l > 235 { wh += 1 }
            if l < 40 { dk += 1 }
            let ci = min(gw - 1, x * gw / w) + min(gh - 1, y * gh / h) * gw
            cell[ci] += l; cellN[ci] += 1
            x += sx
        }
        y += sy
    }
    return (n > 0 ? wh / n : 0, n > 0 ? dk / n : 0, zip(cell, cellN).map { $0.1 > 0 ? $0.0 / $0.1 : 0 })
}

let ci = CIContext()
func save(_ pb: CVPixelBuffer, _ name: String) {
    let im = CIImage(cvPixelBuffer: pb)
    let scaled = im.transformed(by: CGAffineTransform(scaleX: 0.5, y: 0.5))
    guard let cg = ci.createCGImage(scaled, from: scaled.extent) else { return }
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(name + ".png")
    guard let d = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(d, cg, nil)
    CGImageDestinationFinalize(d)
}

let asset = AVURLAsset(url: URL(fileURLWithPath: a[1]))
guard let track = asset.tracks(withMediaType: .video).first, let reader = try? AVAssetReader(asset: asset) else {
    print("S6SF no video"); exit(0)
}
let out = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)])
out.alwaysCopiesSampleData = false
reader.add(out)
reader.startReading()

// Stats of every frame near a mark; PNGs saved as the frames stream by (a frame's buffer is not kept).
func near(_ t: Double) -> Bool { marks.contains { t >= $0.t - 2 && t <= $0.t + window } }
var frames: [F] = []
var lastSaved = [[Double]](repeating: [], count: marks.count)
var savedCount = [Int](repeating: 0, count: marks.count)
var total = 0, lastPts = 0.0

func diff(_ x: [Double], _ y: [Double]) -> Double {
    guard x.count == y.count, !x.isEmpty else { return 999 }
    return zip(x, y).map { abs($0 - $1) }.reduce(0, +) / Double(x.count)
}

while reader.status == .reading, let sb = out.copyNextSampleBuffer() {
    guard let pb = CMSampleBufferGetImageBuffer(sb) else { continue }
    let pts = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sb))
    total += 1; lastPts = pts
    guard near(pts) else { continue }
    let s = stats(pb)
    frames.append(F(pts: pts, white: s.0, dark: s.1))
    for (i, m) in marks.enumerated() where pts >= m.t - 0.5 && pts <= m.t + window && savedCount[i] < 40 {
        if diff(s.2, lastSaved[i]) > 5 || (s.0 >= 0.97 && diff(s.2, lastSaved[i]) > 1) {
            save(pb, String(format: "%@__%+07.3fs__W%02.0f", m.label, pts - m.t, min(99, s.0 * 100)))
            lastSaved[i] = s.2; savedCount[i] += 1
        }
    }
}
print(String(format: "S6SF video: %ld frames over %.1f s (frames come only when the screen changes), %ld marks", total, lastPts, marks.count))

for m in marks {
    guard m.t > -1, m.t < lastPts + 1 else { print("S6SF mark \(m.label): outside the video"); continue }
    // The frame on screen at the mark, then every frame up to the window's end.
    let before = frames.last { $0.pts <= m.t }
    let inside = frames.filter { $0.pts > m.t && $0.pts <= m.t + window }
    let seq = (before.map { [$0] } ?? []) + inside
    // Ticks at 60 a second: the frame on screen at each.
    var run = 0, longest = 0, longestEnd = 0, blankTicks = 0, gateLongest = 0
    var runs: [String] = []
    let ticks = Int(window * 60)
    var k = 0
    for i in 0...ticks {
        let t = m.t + Double(i) / 60
        while k + 1 < seq.count && seq[k + 1].pts <= t { k += 1 }
        guard k < seq.count, seq[k].pts <= t else { run = 0; continue }
        if seq[k].white >= 0.97 {
            run += 1; blankTicks += 1
            if run > longest { longest = run; longestEnd = i }
            if Double(i) / 60 <= gate { gateLongest = max(gateLongest, run) }
        } else {
            if run > 0 { runs.append(String(format: "+%.3f..+%.3f s (%ld)", Double(i - run) / 60, Double(i) / 60, run)) }
            run = 0
        }
    }
    if run > 0 { runs.append(String(format: "+%.3f.. (%ld)", Double(ticks + 1 - run) / 60, run)) }
    // Recorded frames in a row that are blank.
    var vr = 0, vLongest = 0
    for f in inside { if f.white >= 0.97 { vr += 1; vLongest = max(vLongest, vr) } else { vr = 0 } }
    let from = Double(longestEnd - longest + 1) / 60, to = Double(longestEnd + 1) / 60
    print(String(format: "S6SF mark %@: %ld frames recorded in %.0f s after the mark (%.1f a second on average); longest blank run %ld ticks of 1/60 s (%.3f s%@); blank ticks in all %ld; recorded frames blank in a row at most %ld",
                 m.label, inside.count, window, Double(inside.count) / window, longest, Double(longest) / 60,
                 longest > 0 ? String(format: ", +%.3f to +%.3f s", from, to) : "", blankTicks, vLongest))
    print("S6SF seq \(m.label): " + seq.prefix(150).map { String(format: "%+.3f W%.0f D%.0f", $0.pts - m.t, $0.white * 100, $0.dark * 100) }.joined(separator: " | "))
    print("S6SF blank runs \(m.label): " + (runs.isEmpty ? "none" : runs.joined(separator: ", ")))
    print("S6SF GATE \(m.label) " + (m.label.contains("f1-after") ? (gateLongest <= 1 ? "PASS" : "FAIL") : "INFO")
          + String(format: " longest blank run in the first %.1f s: %ld ticks of 1/60 s", gate, gateLongest))
}
