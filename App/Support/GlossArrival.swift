import SwiftUI
import AMCore

/// Only the opening overlay owns this view. No clock, delay or gesture of its own.
struct GlossArrival: View {
    static let duration = 1280.0
    let elapsed: Double
    let destination: CGPoint
    let radius: CGFloat

    var body: some View {
        Canvas { context, size in
            let t = elapsed
            let w = size.width, h = size.height
            func stage(_ a: Double, _ b: Double) -> CGFloat { LogoOpening.portion(t, a, b) }
            func mix(_ a: CGFloat, _ b: CGFloat, _ k: CGFloat) -> CGFloat { a + (b - a) * k }
            let x = w/2
            let zoom = stage(490, 1030)
            let width = min(w * 1.24, h * 1.09)
            let s = mix(width * (0.94 + 0.06 * stage(0, 180)), min(width * 1.82, w * 2.25), zoom)
            let cx = mix(x, destination.x, zoom)
            let center = mix(h * 0.49, h * 0.47 - s * 357/1024, zoom)
            let unit = s / 1024
            let px = cx - s/2, py = center - s/2
            let holes = center + 357 * unit
            let red = Color(.sRGB, red: 0.735, green: 0, blue: 0)
            let page = Path(CGRect(origin: .zero, size: size))
            if t < 1120 {
                context.fill(page, with: .color(red))
                context.drawLayer { layer in
                    let frame = CGRect(x: px, y: py, width: s, height: s)
                    layer.draw(Image("GlossBody"), in: frame)
                    let frameID = min(16, max(0, Int(((t - 105) / 25).rounded())))
                    if frameID > 0 {
                        layer.draw(Image("GlossEye\(frameID)"), in: CGRect(x: px + 166*unit, y: py + 255*unit, width: 692*unit, height: 338*unit))
                    }
                    // Extend the housing beyond its square on tall phones, wide windows and iPads.
                    func feather(_ a: CGPoint, _ b: CGPoint) {
                        layer.fill(Path(frame), with: .linearGradient(Gradient(colors: [red, red.opacity(0)]), startPoint: a, endPoint: b))
                    }
                    feather(CGPoint(x: cx,y: py+32*unit),CGPoint(x: cx,y: py+81*unit))
                    feather(CGPoint(x: cx,y: py+984*unit),CGPoint(x: cx,y: py+934*unit))
                    if s < w * 1.14 {
                        feather(CGPoint(x:px+18*unit,y:center),CGPoint(x:px+85*unit,y:center))
                        feather(CGPoint(x:px+1006*unit,y:center),CGPoint(x:px+939*unit,y:center))
                    }
                }
                let iris = hypot(w,h) * stage(835,1120)
                context.fill(Path(ellipseIn: CGRect(x: cx-iris, y: holes-iris, width: iris*2, height: iris*2)), with: .color(Theme.paper))
            } else { context.fill(page, with: .color(Theme.paper)) }
            if t >= 805 {
                let join = stage(1000, Self.duration)
                let r = mix(unit * 33, radius, join)
                for j in -1...1 {
                    let dx = mix(cx+CGFloat(j)*109*unit, destination.x, join)
                    let dy = mix(holes+(j == 0 ? 0 : 34*unit), destination.y, join)
                    context.fill(Path(ellipseIn: CGRect(x:dx-r,y:dy-r,width:2*r,height:2*r)), with: .color(Theme.ink.opacity(stage(805,835))))
                }
            }
        }
        .clipped()
    }
}
