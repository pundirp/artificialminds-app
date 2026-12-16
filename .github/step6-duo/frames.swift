// Step 6 tester duo: reads a screen recording frame by frame (AVFoundation, on the Mac), prints the mean brightness of
// every frame that differs from the one before (and every dark one), and saves as JPEG the frames inside the given
// windows and every mostly dark frame, so a flash of a quarter of a second is seen and counted in frames.
// Usage: swift frames.swift VIDEO OUTDIR PREFIX "a~b,c~d" EVERY
// Windows are in seconds of the video; "-" means none. EVERY is the least gap between two saved frames of a window.
import AVFoundation
import CoreImage
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
let video = URL(fileURLWithPath: a[1])
let outDir = URL(fileURLWithPath: a[2])
let prefix = a[3]
let windows: [(Double, Double)] = (a.count > 4 && a[4] != "-") ? a[4].split(separator: ",").compactMap { w in
    let p = w.split(separator: "~"); guard p.count == 2, let x = Double(p[0]), let y = Double(p[1]) else { return nil }; return (x, y)
} : []
let every = a.count > 5 ? (Double(a[5]) ?? 0.1) : 0.1
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let asset = AVURLAsset(url: video)
guard let track = asset.tracks(withMediaType: .video).first, let reader = try? AVAssetReader(asset: asset) else {
    print("S6D frames \(prefix) cannot read \(video.lastPathComponent)"); exit(0)
}
let output = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
reader.add(output)
reader.startReading()
let ctx = CIContext()
var t0: Double? = nil
var prev = -100.0
var lastSaved = -100.0
var darkSaved = 0
var frames = 0, darkFrames = 0, whiteFrames = 0

func save(_ pb: CVPixelBuffer, _ name: String) {
    let ci = CIImage(cvPixelBuffer: pb)
    let scale = 420.0 / ci.extent.width
    let small = ci.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    guard let cg = ctx.createCGImage(small, from: small.extent) else { return }
    let u = outDir.appendingPathComponent(name + ".png")
    guard let d = CGImageDestinationCreateWithURL(u as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(d, cg, nil)
    CGImageDestinationFinalize(d)
}

while let sb = output.copyNextSampleBuffer() {
    guard let pb = CMSampleBufferGetImageBuffer(sb) else { continue }
    let t = CMSampleBufferGetPresentationTimeStamp(sb).seconds
    if t0 == nil { t0 = t }
    let rt = t - (t0 ?? 0)
    CVPixelBufferLockBaseAddress(pb, .readOnly)
    let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb), bpr = CVPixelBufferGetBytesPerRow(pb)
    var sum = 0.0, n = 0.0, dark = 0.0, white = 0.0
    if let base = CVPixelBufferGetBaseAddress(pb)?.assumingMemoryBound(to: UInt8.self) {
        var y = h / 10   // the status bar is left out of the count
        while y < h {
            var x = 0
            while x < w {
                let p = base + y * bpr + x * 4
                let l = 0.114 * Double(p[0]) + 0.587 * Double(p[1]) + 0.299 * Double(p[2])
                sum += l; n += 1
                if l < 35 { dark += 1 }
                if l > 245 { white += 1 }
                x += 6
            }
            y += 6
        }
    }
    CVPixelBufferUnlockBaseAddress(pb, .readOnly)
    frames += 1
    let luma = n > 0 ? sum / n : 0
    let df = n > 0 ? dark / n : 0, wf = n > 0 ? white / n : 0
    if df > 0.6 { darkFrames += 1 }
    if wf > 0.97 { whiteFrames += 1 }
    if abs(luma - prev) > 1.5 || df > 0.3 {
        print(String(format: "S6D frame %@ t=%.3f luma=%.1f dark=%.2f white=%.2f", prefix, rt, luma, df, wf))
    }
    prev = luma
    let inWindow = windows.contains { rt >= $0.0 && rt <= $0.1 }
    if inWindow && rt - lastSaved >= every {
        save(pb, String(format: "%@-v%07.3f", prefix, rt)); lastSaved = rt
    } else if df > 0.6 && darkSaved < 40 && rt - lastSaved >= 0.05 {
        save(pb, String(format: "%@-dark-v%07.3f", prefix, rt)); lastSaved = rt; darkSaved += 1
    }
}
print("S6D frames \(prefix) total=\(frames) mostlyDark=\(darkFrames) allWhite=\(whiteFrames) length=\(String(format: "%.2f", asset.duration.seconds))")
