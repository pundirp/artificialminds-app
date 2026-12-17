// Step 7 firstrun: cuts the screen video of one repetition into frames around each marked transition.
// Usage: cut-frames VIDEO MARKS_TSV START_EPOCH OUT_DIR PREFIX CAP_TOTAL CAP_WINDOW
// - MARKS_TSV lines: epoch <tab> label <tab> seconds (written by the UI test at the start of each transition).
// - START_EPOCH: the wall clock of the video's time 0 (when simctl said the recording started).
// For each window [mark - 0.3 s, mark + seconds] it decodes every frame and:
// - saves the frame shown at +0.0, then every 0.25 s up to 2.5 s, then every 0.5 s, unless it equals the last saved one;
// - saves every distinct frame of the 0.6 s after the window's first change (tag -c);
// - saves any dark frame (more than 30 percent of the middle of the screen near black) and the first frame of each
//   blank stretch (99 percent of the middle within 3 levels of its light median), and logs blank stretches with their length in frames and ms;
// - prints one summary line per window: S7V <label> frames=.. saved=.. blank=..ms dark=.. settle=..s
// JPEGs are 600 px wide, named <prefix><seq>__<label>__p<ms>ms[-dark|-blank].jpg.
import Foundation
import AVFoundation
import CoreImage
import ImageIO
import UniformTypeIdentifiers

struct Mark { let start: Double; let end: Double; let label: String; let markAt: Double; let cap: Int }

let a = CommandLine.arguments
guard a.count >= 8 else { print("S7V usage error"); exit(2) }
let videoURL = URL(fileURLWithPath: a[1])
let marksText = (try? String(contentsOfFile: a[2], encoding: .utf8)) ?? ""
let startEpoch = Double(a[3]) ?? 0
let outDir = URL(fileURLWithPath: a[4])
let prefix = a[5]
let capTotal = Int(a[6]) ?? 180
let capWindow = Int(a[7]) ?? 10
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

var marks: [Mark] = []
for line in marksText.split(separator: "\n") {
    let f = line.split(separator: "\t").map(String.init)
    guard f.count >= 3, let e = Double(f[0]), let d = Double(f[2]) else { continue }
    let t = e - startEpoch
    let c = f.count >= 4 ? (Int(f[3]) ?? capWindow) : capWindow
    marks.append(Mark(start: max(0, t - 0.3), end: t + d, label: f[1], markAt: t, cap: c))
}
print("S7V marks \(marks.count) start \(startEpoch)")

let asset = AVURLAsset(url: videoURL)
guard let vt = asset.tracks(withMediaType: .video).first else { print("S7V no video track"); exit(1) }
// A reader from a time on: when a reader fails partway (seen on long films), a new one goes on just past the failure.
func makeReader(_ from: Double) -> (AVAssetReader, AVAssetReaderTrackOutput)? {
    guard let r = try? AVAssetReader(asset: asset) else { return nil }
    if from > 0 { r.timeRange = CMTimeRange(start: CMTime(seconds: from, preferredTimescale: 600), end: .positiveInfinity) }
    let o = AVAssetReaderTrackOutput(track: vt, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
    o.alwaysCopiesSampleData = false
    r.add(o)
    guard r.startReading() else { print("S7V reader failed at \(from): \(String(describing: r.error))"); return nil }
    return (r, o)
}

// A grid of luma samples over the middle of the screen (10 % to 90 % down, 4 % to 96 % across).
let gw = 48, gh = 96
func grid(_ pb: CVPixelBuffer) -> [UInt8] {
    CVPixelBufferLockBaseAddress(pb, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
    let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb), bpr = CVPixelBufferGetBytesPerRow(pb)
    guard let base = CVPixelBufferGetBaseAddress(pb) else { return [] }
    let p = base.assumingMemoryBound(to: UInt8.self)
    var g = [UInt8](repeating: 0, count: gw * gh)
    for j in 0..<gh {
        let y = Int(Double(h) * (0.10 + 0.80 * (Double(j) + 0.5) / Double(gh)))
        for i in 0..<gw {
            let x = Int(Double(w) * (0.04 + 0.92 * (Double(i) + 0.5) / Double(gw)))
            let o = y * bpr + x * 4
            let b = Double(p[o]), gr = Double(p[o + 1]), r = Double(p[o + 2])
            g[j * gw + i] = UInt8(min(255, 0.299 * r + 0.587 * gr + 0.114 * b))
        }
    }
    return g
}
func diff(_ x: [UInt8], _ y: [UInt8]) -> Double {
    guard x.count == y.count, !x.isEmpty else { return 999 }
    var s = 0
    for k in 0..<x.count { s += abs(Int(x[k]) - Int(y[k])) }
    return Double(s) / Double(x.count)
}
// Step 7b: dark pixels anywhere in 8 % to 90 % down (under the status bar, over a sheet's edge), every 2nd pixel, so
// a spinner or a line of text counts. A blank frame with none of them is "bare" (nothing but paper).
func fineInk(_ pb: CVPixelBuffer) -> Int {
    CVPixelBufferLockBaseAddress(pb, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
    let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb), bpr = CVPixelBufferGetBytesPerRow(pb)
    guard let base = CVPixelBufferGetBaseAddress(pb) else { return -1 }
    let p = base.assumingMemoryBound(to: UInt8.self)
    var n = 0
    for y in stride(from: h * 8 / 100, to: h * 90 / 100, by: 2) {
        for x in stride(from: w * 4 / 100, to: w * 96 / 100, by: 2) {
            let o = y * bpr + x * 4
            let l = 0.299 * Double(p[o + 2]) + 0.587 * Double(p[o + 1]) + 0.114 * Double(p[o])
            if l < 190 { n += 1 }
        }
    }
    return n
}
func frac(_ g: [UInt8], _ test: (UInt8) -> Bool) -> Double {
    guard !g.isEmpty else { return 0 }
    return Double(g.filter(test).count) / Double(g.count)
}

let ci = CIContext(options: [.useSoftwareRenderer: false])
var totalSaved = 0
var seq = 0
func save(_ pb: CVPixelBuffer, _ label: String, _ rel: Double, _ tag: String) -> Bool {
    guard totalSaved < capTotal else { return false }
    let img = CIImage(cvPixelBuffer: pb)
    let scale = 600.0 / img.extent.width
    let small = img.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    guard let cg = ci.createCGImage(small, from: small.extent) else { return false }
    seq += 1
    let ms = Int((rel * 1000).rounded())
    let name = String(format: "%@%04ld__%@__p%05ldms%@.jpg", prefix, seq, label, max(-999, ms), tag)
    let url = outDir.appendingPathComponent(name)
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else { return false }
    CGImageDestinationAddImage(dest, cg, [kCGImageDestinationLossyCompressionQuality: 0.72] as CFDictionary)
    let ok = CGImageDestinationFinalize(dest)
    if ok { totalSaved += 1 }
    return ok
}

final class WinState {
    var next: Double
    var lastSavedGrid: [UInt8] = []
    var saved = 0
    var frames = 0
    var blankRunStart: Double? = nil
    var blankRunFrames = 0
    var blankTotalMs = 0.0
    var blankRuns: [String] = []
    var darkFrames = 0
    var darkSaved = 0
    var bareRunStart: Double? = nil
    var bareTotalMs = 0.0
    var bareRuns: [String] = []
    var lastChange = 0.0
    var prevGrid: [UInt8] = []
    var bigChanges = 0
    var burstUntil = -99.0
    var burstSaved = 0
    var burstGrid: [UInt8] = []
    // Motion timeline: stretches of frames that differ from the one before (diff > 0.4), merged across gaps < 0.12 s.
    var segs: [String] = []
    var segStart = -99.0, segEnd = -99.0, segMax = 0.0
    var lastBig = 0.0
    var firstChange = -99.0
    init(_ n: Double) { next = n }
    func closeSeg() {
        if segStart > -50 { segs.append(String(format: "%.2f-%.2f:%.0f", segStart, segEnd, segMax)) }
        segStart = -99; segEnd = -99; segMax = 0
    }
}
var states = marks.map { WinState($0.markAt) }
var prevBuf: CVPixelBuffer? = nil
var prevGrid: [UInt8] = []
var prevPTS = -1.0
var decoded = 0

func step(_ k: Int) -> Double { let rel = states[k].next - marks[k].markAt; return rel < 2.5 ? 0.25 : 0.5 }

var from = 0.0, restarts = 0, lastStatus = -1
readLoop: while true {
  guard let ro = makeReader(from) else {
    restarts += 1; if restarts > 30 { break readLoop }; from += 2; continue readLoop
  }
  let reader = ro.0, out = ro.1
  while let sb = out.copyNextSampleBuffer() {
    let pts = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sb))
    guard let pb = CMSampleBufferGetImageBuffer(sb) else { continue }
    decoded += 1
    let g = grid(pb)
    for k in marks.indices {
        let m = marks[k], s = states[k]
        // The frame on screen at each scheduled time is the last one before it: prevBuf.
        while s.next <= pts && s.next <= m.end {
            if let pbuf = prevBuf, !prevGrid.isEmpty, s.saved < m.cap {
                if s.lastSavedGrid.isEmpty || diff(prevGrid, s.lastSavedGrid) > 1.0 {
                    if save(pbuf, m.label, s.next - m.markAt, "") { s.saved += 1; s.lastSavedGrid = prevGrid }
                }
            }
            s.next += step(k)
        }
        guard pts >= m.start && pts <= m.end else { continue }
        s.frames += 1
        let rel = pts - m.markAt
        let dark = frac(g) { $0 < 40 }
        let med = Int(g.sorted()[g.count / 2])
        let white = med >= 200 ? frac(g, { abs(Int($0) - med) <= 3 }) : 0
        if !s.prevGrid.isEmpty {
            let d = diff(g, s.prevGrid)
            if d > 0.6 { s.lastChange = rel }
            if d > 25 { s.bigChanges += 1 }
            if d > 3 { s.lastBig = rel }
            if d > 0.4 && rel > 0 {
                if s.firstChange < -50 { s.firstChange = rel }
                if s.segStart > -50 && rel - s.segEnd < 0.12 { s.segEnd = rel; s.segMax = max(s.segMax, d) }
                else { s.closeSeg(); s.segStart = rel; s.segEnd = rel; s.segMax = d }
            }
            // The first change of the window: every distinct frame of the next 0.6 s (the shape of the transition).
            if m.cap >= 8 && d > 3 && s.burstUntil < -50 && rel > 0 { s.burstUntil = rel + 0.6; s.burstGrid = s.prevGrid }
        }
        if rel <= s.burstUntil && s.burstSaved < 4 && diff(g, s.burstGrid) > 3 {
            if save(pb, m.label, rel, "-c") { s.burstSaved += 1; s.burstGrid = g }
        }
        s.prevGrid = g
        if dark > 0.30 {
            s.darkFrames += 1
            if s.darkSaved < 4, save(pb, m.label, rel, "-dark") { s.darkSaved += 1 }
            if s.darkFrames <= 5 { print(String(format: "S7V dark %@ +%.3fs dark=%.2f median=%ld", m.label, rel, dark, med)) }
        }
        let bare = white > 0.99 && fineInk(pb) < 4
        if bare {
            if s.bareRunStart == nil { s.bareRunStart = rel; _ = save(pb, m.label, rel, "-bare") }
        } else if let b = s.bareRunStart {
            let ms = (rel - b) * 1000
            s.bareTotalMs += ms
            s.bareRuns.append(String(format: "%.2f+%.0fms", b, ms))
            s.bareRunStart = nil
        }
        if white > 0.99 {
            if s.blankRunStart == nil {
                s.blankRunStart = rel; s.blankRunFrames = 0
                _ = save(pb, m.label, rel, "-blank")
            }
            s.blankRunFrames += 1
        } else if let b = s.blankRunStart {
            let ms = (rel - b) * 1000
            s.blankTotalMs += ms
            s.blankRuns.append(String(format: "%.2f+%.0fms/%ldfr", b, ms, s.blankRunFrames))
            s.blankRunStart = nil
        }
    }
    prevBuf = pb; prevPTS = pts; prevGrid = g
  }
  lastStatus = reader.status.rawValue
  if reader.status == .completed { break readLoop }
  print(String(format: "S7V reader stopped at %.2f s, status %ld: %@", prevPTS, lastStatus, String(describing: reader.error)))
  restarts += 1
  if restarts > 30 { break readLoop }
  from = max(prevPTS, from) + 0.5
}
// Windows that run past the video's last frame: the last frame stands for the rest.
for k in marks.indices {
    let m = marks[k], s = states[k]
    if s.next <= m.end, let pbuf = prevBuf, !prevGrid.isEmpty, s.saved < m.cap,
       s.lastSavedGrid.isEmpty || diff(prevGrid, s.lastSavedGrid) > 1.0 {
        if save(pbuf, m.label, s.next - m.markAt, "-last") { s.saved += 1 }
    }
    if let b = s.blankRunStart { s.blankRuns.append(String(format: "%.2f+open/%ldfr", b, s.blankRunFrames)) }
    if let b = s.bareRunStart { s.bareRuns.append(String(format: "%.2f+open", b)) }
    print(String(format: "S7V bare %@ bare=%.0fms runs=[%@]", m.label, s.bareTotalMs, s.bareRuns.joined(separator: " ")))
    s.closeSeg()
    print(String(format: "S7V win %@ at=%.2f frames=%ld saved=%ld+%ld dark=%ld blank=%.0fms runs=[%@] first=+%.2fs lastbig=+%.2fs lastchange=+%.2fs big=%ld",
                 m.label, m.markAt, s.frames, s.saved, s.burstSaved, s.darkFrames, s.blankTotalMs, s.blankRuns.joined(separator: " "), s.firstChange, s.lastBig, s.lastChange, s.bigChanges))
    print("S7V seg \(m.label) " + s.segs.prefix(24).joined(separator: " "))
}
print("S7V decoded \(decoded) frames, saved \(totalSaved) pictures, reader status \(lastStatus), restarts \(restarts)")
