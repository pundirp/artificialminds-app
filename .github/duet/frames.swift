// Makes a film of the opening smaller on this Mac and measures each of its pictures. Usage: frames FILM OUT_PREFIX [LONG_SIDE]
// OUT_PREFIX.mp4: every picture, at its own time, LONG_SIDE pixels high. OUT_PREFIX.csv: for each picture its time, the mean red, green and blue, the
// part of it that is white, black and red, and how much of it changed since the one before.
import AVFoundation
import CoreImage
import Foundation

let a = CommandLine.arguments
guard a.count >= 3 else { exit(2) }
let asset = AVURLAsset(url: URL(fileURLWithPath: a[1])), long = a.count > 3 ? Double(a[3])! : 956
guard let track = asset.tracks(withMediaType: .video).first, let reader = try? AVAssetReader(asset: asset) else { print("DUET frames: cannot be read"); exit(3) }
let output = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)])
output.alwaysCopiesSampleData = false
reader.add(output)
guard reader.startReading() else { print("DUET frames: cannot be started"); exit(3) }
let target = URL(fileURLWithPath: a[2] + ".mp4")
try? FileManager.default.removeItem(at: target)
guard let writer = try? AVAssetWriter(outputURL: target, fileType: .mp4) else { exit(5) }
var input: AVAssetWriterInput?, adaptor: AVAssetWriterInputPixelBufferAdaptor?
let context = CIContext(options: [.cacheIntermediates: false])
var csv = "seconds,r,g,b,white,black,red,changed\n", last: [UInt8] = [], count = 0, W = 0, H = 0, w2 = 0, h2 = 0
while let s = output.copyNextSampleBuffer() {
    autoreleasepool {
        guard let px = CMSampleBufferGetImageBuffer(s) else { return }
        let t = CMSampleBufferGetPresentationTimeStamp(s)
        let w = CVPixelBufferGetWidth(px), h = CVPixelBufferGetHeight(px)
        if W == 0 {
            W = w; H = h
            let k = min(1, long / Double(max(w, h)))
            w2 = Int(Double(w) * k) / 2 * 2; h2 = Int(Double(h) * k) / 2 * 2
            let settings: [String: Any] = [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w2, AVVideoHeightKey: h2,
                AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: long > 1000 ? (CMTimeGetSeconds(asset.duration) > 40 ? 1_800_000 : 3_500_000) : 2_600_000, AVVideoAllowFrameReorderingKey: false] as [String: Any]]
            let i = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
            i.expectsMediaDataInRealTime = false
            i.mediaTimeScale = 6000
            adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: i, sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA), kCVPixelBufferWidthKey as String: w2, kCVPixelBufferHeightKey as String: h2,
                kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any]])
            writer.add(i); input = i
            guard writer.startWriting() else { print("DUET frames: cannot be written"); exit(6) }
            writer.startSession(atSourceTime: .zero)
        }
        // the numbers, on a grid of about 96 x 200 points
        CVPixelBufferLockBaseAddress(px, .readOnly)
        let line = CVPixelBufferGetBytesPerRow(px), base = CVPixelBufferGetBaseAddress(px)!.assumingMemoryBound(to: UInt8.self)
        let sx = max(1, w / 96), sy = max(1, h / 200)
        var now: [UInt8] = []; now.reserveCapacity(3 * (w / sx + 1) * (h / sy + 1))
        var r = 0, g = 0, b = 0, white = 0, black = 0, red = 0, n = 0, y = sy / 2
        while y < h {
            var x = sx / 2
            while x < w {
                let p = base + y * line + x * 4, pb = Int(p[0]), pg = Int(p[1]), pr = Int(p[2])
                r += pr; g += pg; b += pb; n += 1
                if pr > 238, pg > 238, pb > 236 { white += 1 }
                if pr < 24, pg < 24, pb < 24 { black += 1 }
                if pr > 110, pg < 75, pb < 75 { red += 1 }
                now.append(p[2]); now.append(p[1]); now.append(p[0])
                x += sx
            }
            y += sy
        }
        CVPixelBufferUnlockBaseAddress(px, .readOnly)
        var changed = 0
        if last.count == now.count { var i = 0; while i < now.count { if abs(Int(now[i]) - Int(last[i])) > 12 { changed += 1 }; i += 1 } }
        last = now
        let m = Double(max(n, 1))
        csv += String(format: "%.4f,%.1f,%.1f,%.1f,%.4f,%.4f,%.4f,%.4f\n", CMTimeGetSeconds(t), Double(r) / m, Double(g) / m, Double(b) / m,
                      Double(white) / m, Double(black) / m, Double(red) / m, Double(changed) / (3 * m))
        // the smaller picture
        guard let pool = adaptor?.pixelBufferPool, let input else { return }
        var small: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &small)
        guard let to = small else { return }
        let image = CIImage(cvPixelBuffer: px).transformed(by: CGAffineTransform(scaleX: CGFloat(w2) / CGFloat(w), y: CGFloat(h2) / CGFloat(h)), highQualityDownsample: true)
        context.render(image, to: to, bounds: CGRect(x: 0, y: 0, width: w2, height: h2), colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        var waits = 0
        while !input.isReadyForMoreMediaData, waits < 4000 { usleep(1000); waits += 1 }
        if adaptor!.append(to, withPresentationTime: t) { count += 1 }
    }
}
input?.markAsFinished()
let done = DispatchSemaphore(value: 0)
writer.finishWriting { done.signal() }
done.wait()
try? csv.write(toFile: a[2] + ".csv", atomically: true, encoding: .utf8)
let bytes = ((try? FileManager.default.attributesOfItem(atPath: a[1]))?[.size] as? Int) ?? 0, after = ((try? FileManager.default.attributesOfItem(atPath: target.path))?[.size] as? Int) ?? 0
print("DUET frames: \(count) pictures, \(W)x\(H) to \(w2)x\(h2), \(bytes / 1024) to \(after / 1024) KB, writer \(writer.status.rawValue)")
