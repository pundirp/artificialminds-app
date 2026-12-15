import SwiftUI
import AMCore

// The website's card motions for cards 2, 3, 5, 7, 8, 9 and 10, drawn natively over the open card's drawing.
// Each is modelled on card 6's Lamp (HomeView.swift), which compiled: a TimelineView paused when still, a
// GeometryReader for the drawing's box, positions in percent of the picture, no hit testing.
// WRITTEN, NEVER COMPILED (sitting 5, CI blocked): see NOTES.md.

/// Card 2: the phone on the empty seat lights, its halo follows, a typing bubble rises with three waving dots.
struct PhoneGlow: View {
    var still: Bool
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(paused: still)) { tl in
            let s = CardKeys.phone(tl.date.timeIntervalSince(start), reduced: still)
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                let ph = CardKeys.phone
                let x = w * ph.x / 100, y = h * ph.y / 100
                let haloW = w * ph.halo / 100
                let bubbleW = w * ph.bubble / 100, bubbleH = bubbleW * 0.56
                ZStack {
                    Ellipse()
                        .fill(RadialGradient(colors: [.white.opacity(0), .white.opacity(0.85), .white.opacity(0.35), .white.opacity(0)],
                                             center: .center, startRadius: 0, endRadius: haloW / 2))
                        .frame(width: haloW, height: haloW / 2)
                        .position(x: x, y: y)
                        .opacity(s.halo)
                    RoundedRectangle(cornerRadius: h * ph.h / 100 * 0.3)
                        .fill(Color(red: 249/255, green: 233/255, blue: 232/255))
                        .frame(width: w * ph.w / 100, height: h * ph.h / 100)
                        .position(x: x, y: y)
                        .opacity(s.screen)
                    Bubble(dots: s.dots)
                        .frame(width: bubbleW, height: bubbleH)
                        .shadow(color: Color(red: 17/255, green: 17/255, blue: 17/255).opacity(0.3), radius: 1.5, x: 1, y: 1.5)
                        // The tail's tip (55 of the svg's 56 units down) sits at `tip` percent of the picture.
                        .position(x: x, y: h * ph.tip / 100 - bubbleH * 55 / 56 + bubbleH / 2 + s.bubbleDrop)
                        .opacity(s.bubble)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { start = Date() }
    }
}

/// The typing bubble: the website's path (a rounded box with a tail) in a 100 x 56 box, and three dots.
private struct Bubble: View {
    var dots: [(opacity: Double, lift: Double)]

    var body: some View {
        GeometryReader { g in
            let k = g.size.width / 100
            ZStack(alignment: .topLeading) {
                BubbleShape().fill(Color.white)
                ForEach(0..<min(3, dots.count), id: \.self) { i in
                    Circle()
                        .fill(Color(red: 195/255, green: 38/255, blue: 28/255))   // --bubble-dot, the site's red
                        .frame(width: 8.8 * k, height: 8.8 * k)
                        .position(x: (30 + 20 * CGFloat(i)) * k, y: 22 * k + CGFloat(dots[i].lift) * k)   // the lift is in the svg's own units
                        .opacity(dots[i].opacity)
                }
            }
        }
    }
}

/// M22 2H78A20 20 0 0 1 78 42H56L50 55L44 42H22A20 20 0 0 1 22 2Z, in a 100-wide box.
private struct BubbleShape: Shape {
    func path(in r: CGRect) -> Path {
        let k = r.width / 100
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * k, y: r.minY + y * k) }
        var path = Path()
        path.move(to: p(22, 2))
        path.addLine(to: p(78, 2))
        path.addArc(center: p(78, 22), radius: 20 * k, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
        path.addLine(to: p(56, 42))
        path.addLine(to: p(50, 55))
        path.addLine(to: p(44, 42))
        path.addLine(to: p(22, 42))
        path.addArc(center: p(22, 22), radius: 20 * k, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
        path.closeSubpath()
        return path
    }
}

/// The site's one red, as the canvases of cards 3 and 5 read it.
private let fxRed = (r: 195.0 / 255, g: 38.0 / 255, b: 28.0 / 255)

/// Soft red dots, each a radial gradient (the website's `dot`: 0.95, 0.8 and 0.26 of its strength at 0, 28 and
/// 50 percent of its radius, nothing at the edge).
private func drawDots(_ dots: [CardKeys.Dot], in ctx: GraphicsContext) {
    for d in dots {
        let c = CGPoint(x: d.x, y: d.y)
        let g = Gradient(stops: [
            .init(color: Color(red: fxRed.r, green: fxRed.g, blue: fxRed.b).opacity(d.a * 0.95), location: 0),
            .init(color: Color(red: fxRed.r, green: fxRed.g, blue: fxRed.b).opacity(d.a * 0.8), location: 0.28),
            .init(color: Color(red: fxRed.r, green: fxRed.g, blue: fxRed.b).opacity(d.a * 0.26), location: 0.5),
            .init(color: Color(red: fxRed.r, green: fxRed.g, blue: fxRed.b).opacity(0), location: 1),
        ])
        let rect = CGRect(x: d.x - d.r, y: d.y - d.r, width: d.r * 2, height: d.r * 2)
        ctx.fill(Path(ellipseIn: rect), with: .radialGradient(g, center: c, startRadius: 0, endRadius: d.r))
    }
}

/// Card 3: red signals climb the child's roots to the foot of the trunk.
struct RootPulses: View {
    var still: Bool
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(paused: still)) { tl in
            let clock = tl.date.timeIntervalSince(start)
            Canvas { ctx, size in
                drawDots(CardKeys.rootDots(clock, w: Double(size.width), h: Double(size.height), reduced: still), in: ctx)
            }
        }
        .allowsHitTesting(false)
        .onAppear { start = Date() }
    }
}

/// Card 5: the lattice's paper cards flash red. A red copy of the drawing (its tones with the red multiplied
/// over them) shows through each card's outline at that card's level. Nothing with Reduce Motion, as the website.
struct LatticeFlashes: View {
    var url: URL
    var still: Bool
    @State private var start = Date()

    var body: some View {
        if still {
            Color.clear
        } else {
            StoredImage(url: url, tint: .clear, contentMode: .fit, alt: "")
                .grayscale(1)
                .colorMultiply(Color(red: 0.93, green: 0.55, blue: 0.51))
                .mask {
                    TimelineView(.animation) { tl in
                        let levels = CardKeys.latticeLevels(tl.date.timeIntervalSince(start))
                        Canvas { ctx, size in
                            for (k, poly) in CardKeys.latticeCards.enumerated() where levels[k] > 0.004 {
                                var path = Path()
                                for i in stride(from: 0, to: poly.count - 1, by: 2) {
                                    let p = CGPoint(x: poly[i] * size.width, y: poly[i + 1] * size.height)
                                    if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                                }
                                path.closeSubpath()
                                ctx.fill(path, with: .color(.black.opacity(levels[k])))
                            }
                        }
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .onAppear { start = Date() }
        }
    }
}

/// Card 7: the reader's crossed foot swings about the ankle, and the white inside the lamp's shade glows pink.
/// The foot is three pictures cut by the website for this (the patch behind it, the foot, the cuff over it); at
/// rest they are the drawing exactly. The lamp is a pink box under a cover that is clear over the opening,
/// multiplied onto the drawing. With Reduce Motion the foot stays as drawn and the lamp stays lit.
struct ReaderFoot: View {
    var drawing: URL
    var still: Bool
    @State private var start = Date()

    /// The website's cut pictures beside the card's own file: 17-canon-reader-<name>-700.webp.
    private func part(_ name: String) -> URL {
        drawing.deletingLastPathComponent().appendingPathComponent("17-canon-reader-\(name)-700.webp")
    }

    var body: some View {
        TimelineView(.animation(paused: still)) { tl in
            let t = tl.date.timeIntervalSince(start)
            let angle = CardKeys.footAngle(t, reduced: still)
            let glow = CardKeys.readerLampLevel(t, reduced: still)
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                let lamp = CardKeys.readerLamp
                ZStack(alignment: .topLeading) {
                    if !still {
                        StoredImage(url: part("patch"), tint: .clear, contentMode: .fit, alt: "")
                        StoredImage(url: part("foot"), tint: .clear, contentMode: .fit, alt: "")
                            .rotationEffect(.degrees(angle), anchor: UnitPoint(x: CardKeys.readerPivot.0, y: CardKeys.readerPivot.1))
                        StoredImage(url: part("cuff"), tint: .clear, contentMode: .fit, alt: "")
                    }
                    ZStack(alignment: .topLeading) {
                        Rectangle()
                            .fill(Color(red: 237/255, green: 190/255, blue: 187/255))
                            .frame(width: w * lamp.2, height: h * lamp.3)
                            .offset(x: w * lamp.0, y: h * lamp.1)
                        StoredImage(url: part("lamp"), tint: .clear, contentMode: .fit, alt: "")
                    }
                    .compositingGroup()
                    .blendMode(.multiply)
                    .opacity(glow)
                }
                .frame(width: w, height: h, alignment: .topLeading)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { start = Date() }
    }
}

/// Card 10: the greeting. Over the drawing lie its two patches, the spectacles and the cap (the website's cut
/// pictures); the spectacles nod about the arm's bend, the cap tips about its back edge, and a soft light crosses
/// the glass of both lenses and the viewfinder. The layer shows only while a greeting is under way. Nothing is
/// drawn or fetched with Reduce Motion.
struct LensGreeting: View {
    var drawing: URL
    var still: Bool
    @State private var start = Date()

    /// How the light is laid on the glass. The light is white, and white laid on with the screen blend gives exactly
    /// what white laid on normally gives (screen: s + d - s * d; over: s + d * (1 - a); a premultiplied white has
    /// s = a), so the normal way draws the same picture. Step 4, F22: on the iPhone 17 simulator, with animations on,
    /// the whole window went black 0.6 s after this card opened, the moment its light first shows (0.3 s in); a blend
    /// asks the renderer for what lies behind the layer, the normal way does not. `-uiTestingOld F22` keeps the old
    /// blend, Debug builds only, to compare the two in one run.
    static var lightBlend: BlendMode { TestSwitch.old("F22") ? .screen : .normal }

    private func part(_ name: String) -> URL {
        drawing.deletingLastPathComponent().appendingPathComponent("27-lora-camera-\(name)-700.webp")
    }

    var body: some View {
        if still {
            Color.clear
        } else {
            TimelineView(.animation) { tl in
                let g = CardKeys.greeting(tl.date.timeIntervalSince(start))
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    ZStack(alignment: .topLeading) {
                        StoredImage(url: drawing, tint: .clear, contentMode: .fit, alt: "")
                        StoredImage(url: part("cap-patch"), tint: .clear, contentMode: .fit, alt: "")
                        StoredImage(url: part("spec-patch"), tint: .clear, contentMode: .fit, alt: "").opacity(g.specPatch)
                        StoredImage(url: part("spec"), tint: .clear, contentMode: .fit, alt: "")
                            .rotationEffect(.degrees(g.spec), anchor: UnitPoint(x: CardKeys.specPivot.0, y: CardKeys.specPivot.1))
                        StoredImage(url: part("cap"), tint: .clear, contentMode: .fit, alt: "")
                            .rotationEffect(.degrees(g.cap), anchor: UnitPoint(x: CardKeys.capPivot.0, y: CardKeys.capPivot.1))
                        ForEach(0..<CardKeys.lensGlass.count, id: \.self) { i in
                            let gl = CardKeys.lensGlass[i]
                            LightBand(x: g.bandX, turn: CardKeys.lensSlant - gl.4)
                                .frame(width: w * gl.2, height: h * gl.3)
                                .mask(Ellipse().fill(RadialGradient(colors: [.black, .black, .clear], center: .center,
                                                                    startRadius: 0, endRadius: min(w * gl.2, h * gl.3) / 2)))
                                .rotationEffect(.degrees(gl.4))
                                .position(x: w * gl.0, y: h * gl.1)
                                .blendMode(LensGreeting.lightBlend)
                                .opacity(g.glass)
                        }
                        let vf = CardKeys.viewfinder
                        LightBand(x: g.viewfinderBandX, turn: CardKeys.lensSlant)
                            .frame(width: w * vf.2, height: h * vf.3)
                            .clipShape(RoundedRectangle(cornerRadius: w * vf.4 / 1348))
                            .offset(x: w * vf.0, y: h * vf.1)
                            .blendMode(LensGreeting.lightBlend)
                            .opacity(g.viewfinder)
                    }
                    .frame(width: w, height: h, alignment: .topLeading)
                    .opacity(g.visible ? g.layer : 0)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear { start = Date() }
        }
    }
}

/// A soft white band, 55 percent of its box wide and tall enough to cross it when turned, moved `x` percent
/// of its own width across (the website's .cardfx-lens-band).
private struct LightBand: View {
    var x: Double
    var turn: Double

    var body: some View {
        GeometryReader { g in
            let bw = g.size.width * 0.55
            LinearGradient(colors: [.white.opacity(0), .white.opacity(0.9), .white.opacity(0)], startPoint: .leading, endPoint: .trailing)
                .frame(width: bw, height: g.size.height * 2.4)
                .offset(x: bw * x / 100)
                .rotationEffect(.degrees(turn))
                .position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .clipped()
    }
}

/// Loads a picture from the store or the site for a shader (a weight map), once.
private struct ShaderPicture {
    static func load(_ url: URL, model: AppModel) async -> Image? {
        guard let fetcher = model.fetcher, let f = try? await fetcher.file(url, expected: nil),
              let ui = UIImage(data: f.data) else { return nil }
        return Image(uiImage: ui)
    }
}

/// Card 9: every few seconds the robot arm shudders and the cuff swings, by the website's shader: the drawing is
/// redrawn with each point moved by the arm's and the cuff's turns, weighted by the website's weight map.
/// Until the map has loaded, and with Reduce Motion, the drawing stays still.
struct ArmShake: View {
    var drawing: URL
    var still: Bool
    @Environment(AppModel.self) private var model
    @State private var weights: Image?
    @State private var start = Date()

    var body: some View {
        Group {
            if let weights, !still {
                TimelineView(.animation) { tl in
                    let a = CardKeys.armShake(tl.date.timeIntervalSince(start))
                    GeometryReader { g in
                        StoredImage(url: drawing, tint: .clear, contentMode: .fit, alt: "")
                            .distortionEffect(
                                ShaderLibrary.amArmShake(
                                    .image(weights),
                                    .float2(g.size.width, g.size.height),
                                    .float2(CardKeys.armSize.w, CardKeys.armSize.h),
                                    .float2(CardKeys.armJoint.0, CardKeys.armJoint.1),
                                    .float2(CardKeys.cuffPinch.0, CardKeys.cuffPinch.1),
                                    .float(a.theta * .pi / 180),
                                    .float(a.phi * .pi / 180)),
                                maxSampleOffset: CGSize(width: 40, height: 40))
                    }
                }
            } else {
                Color.clear
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            guard !still else { return }
            weights = await ShaderPicture.load(drawing.deletingLastPathComponent()
                .appendingPathComponent("26-folding-arm-shirt-weights.webp"), model: model)
            start = Date()
        }
    }
}

/// Card 8: the gust, by the website's shader. The wind (AMCore's Gust, equal to the website's signals) moves on
/// each frame; the drawing is redrawn with each point moved by the van's sway, the awning's ripple, the baker's
/// breath, her apron and her head, weighted by the essay's two weight maps. Still with Reduce Motion and until both
/// maps have loaded.
struct TruckGust: View {
    var drawing: URL
    var still: Bool
    @Environment(AppModel.self) private var model
    @State private var maps: (Image, Image)?
    @State private var wind = GustClock()

    /// The wind, kept in a reference so a frame can move it on without a state change of its own.
    final class GustClock {
        var gust = Gust()
        var last: Date?
        func state(at now: Date) -> Gust.State {
            if let last { gust.advance(min(0.25, max(0, now.timeIntervalSince(last)))) }
            last = now
            return gust.state
        }
    }

    var body: some View {
        Group {
            if let maps, !still {
                TimelineView(.animation) { tl in
                    let s = wind.state(at: tl.date)
                    GeometryReader { g in
                        StoredImage(url: drawing, tint: .clear, contentMode: .fit, alt: "")
                            .distortionEffect(
                                ShaderLibrary.amGust(
                                    .image(maps.0), .image(maps.1),
                                    .float2(g.size.width, g.size.height),
                                    .float2(Gust.size.w, Gust.size.h),
                                    .float2(Gust.pivot.0, Gust.pivot.1),
                                    .float2(Gust.neck.0, Gust.neck.1),
                                    .float(s.th * .pi / 180), .float(s.awA), .float(s.awB), .float(s.phase),
                                    .float(s.br), .float(s.ap), .float(s.tilt * .pi / 180)),
                                maxSampleOffset: CGSize(width: 30, height: 30))
                    }
                }
            } else {
                Color.clear
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            guard !still else { return }
            let base = URL(string: "https://artificial-minds.org/feeding-an-ai-agent-the-facts/feeding-agent-art/")!
            async let a = ShaderPicture.load(base.appendingPathComponent("01-hero-truck-weights.png"), model: model)
            async let b = ShaderPicture.load(base.appendingPathComponent("01-hero-truck-weights2.png"), model: model)
            if let x = await a, let y = await b { maps = (x, y) }
        }
    }
}
