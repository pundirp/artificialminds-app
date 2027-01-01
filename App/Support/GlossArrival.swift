import SwiftUI
import ImageIO
import AMCore

/// Paints the television that the app's opening begins with. LogoArrival has its numbers, and Opening its time. It is a part of the
/// opening's picture: it has no clock, no delay and no gesture of its own.
struct GlossArrival: View {
    var ms: Double
    var pictures: GlossPictures?
    /// The red of the television's housing.
    static let red = Image("GlossRed")

    var body: some View {
        Canvas { context, size in
            let w = Double(size.width), h = Double(size.height), s = Trampoline.fit(w,h)
            let t = ms/1000, mid = w/2, top = h/2-405*s
            if t < 1.14 {
                let u = Trampoline.ease(t,0,0.28)
                let side = min(w*1.235536,h*1.086076)*(1-u)+450*s*u
                let y = 0.49*h*(1-u)+(top+232*s)*u
                let box = CGRect(x:mid-side/2,y:y-side/2,width:side,height:side)
                let wipe = Trampoline.ease(t,0.53,1.14)
                let line = (h+10)*(1-wipe)-10*wipe
                var red = Path()
                red.move(to:.zero); red.addLine(to:CGPoint(x:w,y:0))
                for j in 0...120 {
                    let x = w*Double(120-j)/120
                    let p = (x-mid)/(195*s)
                    red.addLine(to:CGPoint(x:x, y:line-58*s*sin(.pi*wipe)*max(0,1-p*p)))
                }
                red.closeSubpath()
                var glass = context
                glass.clip(to:red)
                glass.draw(Self.red,in:CGRect(origin:.zero,size:size))
                if let body = pictures?.body {
                    glass.draw(body,in:box)
                    let k = side/1024
                    if let eyes = pictures?.eyes(Int((Trampoline.ease(t,0.15,0.47)*16).rounded())) {
                        glass.draw(eyes,in:CGRect(x:box.minX+166*k,y:box.minY+255*k,width:692*k,height:338*k))
                    }
                    // Cover each recess with adjacent housing as its ink comes loose.
                    for i in 0..<3 {
                        let cx = box.minX+Double(403+109*i)*k, cy = box.minY+(i==1 ? 869.0:903.0)*k
                        var patch = glass
                        patch.opacity = Trampoline.ease(t,0.555,i==1 ? 0.64:0.635)
                        patch.clip(to:Path(ellipseIn:CGRect(x:cx-45*k,y:cy-45*k,width:90*k,height:90*k)))
                        patch.draw(body,in:box.offsetBy(dx:Double(403+109*i-284)*k,dy:0))
                    }
                }
            }
            context.translateBy(x:mid-195*s,y:top)
            context.scaleBy(x:s,y:s)
            let reach = Trampoline.ease(t,0.86,1.11)*(1-Trampoline.ease(t,1.82,2.1))
            if reach > 0 {
                let y = 614+1.32*Trampoline.bend(t)
                var cord = Path()
                cord.move(to:CGPoint(x:195-165*reach,y:614))
                cord.addCurve(to:CGPoint(x:195+165*reach,y:614),control1:CGPoint(x:195-105*reach,y:y),control2:CGPoint(x:195+105*reach,y:y))
                context.stroke(cord,with:.color(Theme.ink),style:StrokeStyle(lineWidth:2,lineCap:.round))
            }
            for i in 0..<3 {
                let a = Trampoline.dot(i,t)
                let dot = Path { p in
                    LogoInk.dot(in:&p,wide:a.rx/23,tall:a.ry/23) { CGPoint(x:a.x+$0,y:a.y+$1) }
                }
                context.fill(dot,with:.color(Theme.ink.opacity(Trampoline.ease(t,0.53,0.61))))
            }
        }
    }
}

/// The television's pictures, while the opening needs them: 18 MB once they are all unpacked. They are files of their own and not in the
/// app's catalogue, because the system keeps what it takes from there. The body is there at once, for the first picture of the app. The eyes
/// are unpacked beside the main thread, which loads Home at that time, and are there before they move.
@MainActor
final class GlossPictures {
    let body: Image?
    private var looks = [Image?](repeating: nil, count: LogoArrival.looks + 1)

    init() {
        body = Image("GlossStart")
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            for n in 1...LogoArrival.looks {
                guard let picture = Self.unpacked("gloss-eyes-\(n)") else { continue }
                DispatchQueue.main.async { self?.looks[n] = picture }
            }
        }
    }

    /// The newest one that is there. Nil: the body's own.
    func eyes(_ look: Int) -> Image? { looks[...look].last { $0 != nil } ?? nil }

    nonisolated private static func unpacked(_ name: String) -> Image? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "jpg"), let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let picture = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return nil }
        return Image(decorative: picture, scale: 1)
    }
}
