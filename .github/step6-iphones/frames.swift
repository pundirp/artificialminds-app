// Step 6 tester iphones: reads a simulator screen video frame by frame and, for each mark the tests wrote, prints the
// frames in the mark's window (time, mean brightness, share of near-white and near-black) and saves chosen frames as
// PNG for the publish step: frames at fixed offsets after the mark and every frame that differs clearly from the last
// one saved ("distinct"), so a flash of a wrong screen, a black frame or a blank page between two right screens shows.
// Usage: frames VIDEO START_EPOCH MARKS_FILE OUT_DIR VIDEO_TAG
// MARKS_FILE lines: epoch|label|window seconds|offsets (comma list, may be empty)|most distinct frames to save
import Foundation
import AVFoundation
import CoreImage
import CoreVideo
import ImageIO
import UniformTypeIdentifiers

struct Mark {
    let t: Double          // seconds into the video
    let label: String
    let window: Double
    let offsets: [Double]
    let distinct: Int
}

struct Stats {
    var luma: Double = 0
    var white: Double = 0
    var dark: Double = 0
    var sig: [Double] = []
}

let args = CommandLine.arguments
if args.count < 6 {
    print("S6V usage: frames VIDEO START MARKS OUTDIR TAG")
    exit(1)
}
let videoPath = args[1]
let start = Double(args[2].trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
let marksPath = args[3]
let outDir = args[4]
let tag = args[5]

var marks: [Mark] = []
if let text = try? String(contentsOfFile: marksPath, encoding: .utf8) {
    for line in text.split(separator: "\n") {
        let p = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        if p.count < 5 { continue }
        guard let e = Double(p[0]) else { continue }
        let offs = p[3].split(separator: ",").compactMap { Double($0) }
        marks.append(Mark(t: e - start, label: p[1], window: Double(p[2]) ?? 3, offsets: offs, distinct: Int(p[4]) ?? 0))
    }
}

func stats(_ pb: CVPixelBuffer) -> Stats {
    CVPixelBufferLockBaseAddress(pb, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
    var s = Stats()
    guard let raw = CVPixelBufferGetBaseAddress(pb) else { return s }
    let base = raw.assumingMemoryBound(to: UInt8.self)
    let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb), bpr = CVPixelBufferGetBytesPerRow(pb)
    let sx = max(1, w / 90), sy = max(1, h / 180)
    let gw = 12, gh = 24
    var cell = [Double](repeating: 0, count: gw * gh)
    var cellN = [Double](repeating: 0, count: gw * gh)
    var n = 0.0, sum = 0.0, wh = 0.0, dk = 0.0
    var y = 0
    while y < h {
        var x = 0
        while x < w {
            let p = base + y * bpr + x * 4
            let b = Double(p[0]), g = Double(p[1]), r = Double(p[2])
            let l = 0.299 * r + 0.587 * g + 0.114 * b
            sum += l; n += 1
            if l > 235 { wh += 1 }
            if l < 40 { dk += 1 }
            let ci = min(gw - 1, x * gw / w) + min(gh - 1, y * gh / h) * gw
            cell[ci] += l; cellN[ci] += 1
            x += sx
        }
        y += sy
    }
    if n > 0 { s.luma = sum / n; s.white = wh / n; s.dark = dk / n }
    s.sig = zip(cell, cellN).map { $0.1 > 0 ? $0.0 / $0.1 : 0 }
    return s
}

func sigDiff(_ a: [Double], _ b: [Double]) -> Double {
    if a.count != b.count || a.isEmpty { return 999 }
    var d = 0.0
    for i in 0..<a.count { d += abs(a[i] - b[i]) }
    return d / Double(a.count)
}

let ciContext = CIContext()
var savedCount = 0
func save(_ pb: CVPixelBuffer, _ name: String) {
    let ci = CIImage(cvPixelBuffer: pb)
    guard let cg = ciContext.createCGImage(ci, from: ci.extent) else { return }
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(name + ".png")
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(dest, cg, nil)
    CGImageDestinationFinalize(dest)
    savedCount += 1
}

func clean(_ s: String) -> String {
    String(s.map { ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" || $0 == ".") ? $0 : "-" })
}

let asset = AVURLAsset(url: URL(fileURLWithPath: videoPath))
guard let track = asset.tracks(withMediaType: .video).first else {
    print("S6V \(tag): no video track")
    exit(0)
}
guard let reader = try? AVAssetReader(asset: asset) else {
    print("S6V \(tag): no reader")
    exit(0)
}
let output = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)])
output.alwaysCopiesSampleData = false
reader.add(output)
reader.startReading()

// Per mark: the frames seen in its window, the targets not yet saved, the last saved signature.
var seq: [Int: [String]] = [:]
var pending: [Int: [Double]] = [:]
var lastSig: [Int: [Double]] = [:]
var distinctLeft: [Int: Int] = [:]
var savedNames: [Int: [String]] = [:]
var darkSpan: [Int: (Double, Double, Int)] = [:]
var whiteSpan: [Int: [(Double, Double, Int)]] = [:]
var minLuma: [Int: (Double, Double)] = [:]
var darkSaved: [Int: (Int, Double)] = [:]
for (i, m) in marks.enumerated() {
    pending[i] = m.offsets.sorted()
    distinctLeft[i] = m.distinct
}

var prev: (pts: Double, sb: CMSampleBuffer, st: Stats)? = nil
var frames = 0
var firstPts = -1.0, lastPts = 0.0

func handle(_ cur: (pts: Double, sb: CMSampleBuffer, st: Stats), until next: Double) {
    guard let pb = CMSampleBufferGetImageBuffer(cur.sb) else { return }
    for (i, m) in marks.enumerated() {
        // The frame is on screen from cur.pts until next.
        let a = cur.pts - m.t, b = next - m.t
        if b <= 0 || a > m.window { continue }
        let off = max(0, a)
        let st = cur.st
        var list = seq[i] ?? []
        if list.count < 160 {
            list.append(String(format: "+%.3f L%.0f W%.0f D%.0f", a, st.luma, st.white * 100, st.dark * 100))
        }
        seq[i] = list
        if let ml = minLuma[i] { if st.luma < ml.0 { minLuma[i] = (st.luma, a) } } else { minLuma[i] = (st.luma, a) }
        if st.dark >= 0.5 {
            if let d = darkSpan[i] { darkSpan[i] = (d.0, b, d.2 + 1) } else { darkSpan[i] = (off, b, 1) }
        }
        if st.white >= 0.97 {
            var ws = whiteSpan[i] ?? []
            if let last = ws.last, abs(last.1 - off) < 0.001 { ws[ws.count - 1] = (last.0, b, last.2 + 1) } else { ws.append((off, b, 1)) }
            whiteSpan[i] = ws
        }
        var names = savedNames[i] ?? []
        // Fixed offsets: the frame on screen at mark + offset.
        var p = pending[i] ?? []
        while let o = p.first, o < b {
            if o >= a - 0.0001 || o < a {
                let n = String(format: "v%04d__video-%@__%@-at-%05.2fs", savedCount + 1, clean(tag), clean(m.label), o)
                save(pb, n); names.append(String(format: "%.2f", o))
            }
            p.removeFirst()
        }
        pending[i] = p
        // Distinct frames: every frame that differs clearly from the last one saved for this mark.
        if (distinctLeft[i] ?? 0) > 0 {
            let d = sigDiff(st.sig, lastSig[i] ?? [])
            if d > 6 {
                let n = String(format: "v%04d__video-%@__%@-frame-%06.3fs", savedCount + 1, clean(tag), clean(m.label), off)
                save(pb, n); names.append(String(format: "d%.3f", off))
                lastSig[i] = st.sig
                distinctLeft[i] = (distinctLeft[i] ?? 0) - 1
            }
        }
        // A frame mostly black: kept (two per mark at most, each darker than the last kept).
        let ds = darkSaved[i] ?? (0, 0)
        if st.dark >= 0.3 && ds.0 < 2 && st.dark > ds.1 + 0.1 {
            let n = String(format: "v%04d__video-%@__%@-BLACK-%06.3fs", savedCount + 1, clean(tag), clean(m.label), off)
            save(pb, n); names.append(String(format: "k%.3f", off))
            darkSaved[i] = (ds.0 + 1, st.dark)
        }
        savedNames[i] = names
    }
}

while reader.status == .reading, let sb = output.copyNextSampleBuffer() {
    guard let pb = CMSampleBufferGetImageBuffer(sb) else { continue }
    let pts = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sb))
    if firstPts < 0 { firstPts = pts }
    lastPts = pts
    frames += 1
    let st = stats(pb)
    if let pv = prev { handle(pv, until: pts) }
    prev = (pts, sb, st)
}
if let pv = prev { handle(pv, until: pv.pts + 30) }

print(String(format: "S6V %@ frames %d over %.2f s (first pts %.3f), start epoch %.3f, marks %d, saved %d", tag, frames, lastPts - max(0, firstPts), firstPts, start, marks.count, savedCount))
for (i, m) in marks.enumerated() {
    if m.t < -1 || m.t > lastPts + 1 { continue }
    let ml = minLuma[i].map { String(format: "%.0f at +%.2f s", $0.0, $0.1) } ?? "-"
    let dk = darkSpan[i].map { String(format: "%d frames mostly black from +%.2f to +%.2f s", $0.2, $0.0, $0.1) } ?? "no mostly-black frame"
    let wh = (whiteSpan[i] ?? []).map { String(format: "%.2f-%.2f s (%d frames)", $0.0, $0.1, $0.2) }.joined(separator: ", ")
    print(String(format: "S6V %@ mark %@ at %.2f s: min brightness %@; %@; near-white runs: %@; saved %@", tag, m.label, m.t, ml, dk, wh.isEmpty ? "none" : wh, (savedNames[i] ?? []).joined(separator: " ")))
    print("S6V \(tag) seq \(m.label): " + (seq[i] ?? []).joined(separator: " | "))
}
