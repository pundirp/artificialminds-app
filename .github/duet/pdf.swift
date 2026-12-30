// pdf.swift IN.pdf OUTPREFIX: every page of a print as a picture
import AppKit
import PDFKit
let a = CommandLine.arguments
guard let d = PDFDocument(url: URL(fileURLWithPath: a[1])) else { print("no pdf"); exit(1) }
print("pages \(d.pageCount)")
for i in 0..<min(d.pageCount, 14) {
    guard let p = d.page(at: i) else { continue }
    let b = p.bounds(for: .mediaBox), k = 1.6
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(b.width * k), pixelsHigh: Int(b.height * k), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let g = NSGraphicsContext(bitmapImageRep: r)!; NSGraphicsContext.current = g
    NSColor.white.setFill(); NSRect(x: 0, y: 0, width: b.width * k, height: b.height * k).fill()
    g.cgContext.scaleBy(x: k, y: k); p.draw(with: .mediaBox, to: g.cgContext); g.flushGraphics()
    try! r.representation(using: .jpeg, properties: [.compressionFactor: 0.8])!.write(to: URL(fileURLWithPath: a[2] + "-p\(i + 1).jpg"))
}
