import SwiftUI
import AMCore

/// The same label and pair of shoulders, turned onto the left edge of a bookshelf.
struct IntroductionTab: View {
    var side: Bool
    var arrival: Date?
    var restore: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var hover = false
    @State private var pressed = false
    @State private var pull = 0.0
    @State private var poses = Array(repeating: DotPose(), count: 3)
    @State private var interacted = false

    var body: some View {
        Button(action: restore) {
            TabFootprint(side: side) {
                HStack(spacing: 12) {
                    if !side { dots }
                    SmallCapsLabel(text: "Introduction", color: Theme.ink)
                        .fixedSize()
                    if side { dots.frame(width: 4).rotationEffect(.degrees(90)) }
                }
                .padding(.horizontal, 23)
                .padding(.top, 6)
                .frame(minWidth: 162, minHeight: 44)
                .offset(y: -pull)
                .background(alignment: .bottom) {
                    Shoulder(pull: pull).fill(Theme.paper)
                    Rectangle().fill(Theme.paper).frame(height: 2)
                        .padding(.horizontal, 1).offset(y: 1.5)
                    Shoulder(pull: pull).stroke(Theme.hair, lineWidth: 1)
                }
                .rotationEffect(.degrees(side ? -90 : 0))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(TabPress(pressed: $pressed))
        .onHover { hover = $0 }
        .task(id: TabCue(active: hover || pressed, reduced: reduced, arrival: arrival)) {
            if reduced {
                pull = 0
                poses = Array(repeating: DotPose(), count: 3)
            } else if hover || pressed || interacted {
                interacted = true
                await push(out: hover || pressed)
            } else if let arrival {
                let delay = 0.565 + arrival.timeIntervalSinceNow
                guard delay > 0 else { return }
                do { try await Task.sleep(for: .seconds(delay)) } catch { return }
                let start = ContinuousClock.now
                while !Task.isCancelled {
                    let t = seconds(since: start)
                    if t >= 0.601 { break }
                    poses = (0..<3).map { DotPose.hop((t - Double($0)*0.068)/0.465, $0) }
                    do { try await Task.sleep(for: .milliseconds(16)) } catch { return }
                }
                poses = Array(repeating: DotPose(), count: 3)
            }
        }
        .accessibilityLabel("Introduction")
        .accessibilityIdentifier("intro-restore")
    }

    private struct TabCue: Equatable {
        let active: Bool
        let reduced: Bool
        let arrival: Date?
    }

    private var dots: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { i in
                let pose = poses[i]
                let spread = Double(1-i) * min(1, abs(pose.shift)/4) * 0.6
                Circle().fill(Theme.red).frame(width: 4, height: 4)
                    .scaleEffect(x: 1 + pose.squash + pose.stretch, y: 1 - pose.squash)
                    .rotationEffect(.degrees((side ? -22 : 22) * pose.shift))
                    .offset(x: spread + (side ? pose.shift : 0), y: (side ? 0 : pose.shift) - pose.rise)
            }
        }
    }

    private func seconds(since start: ContinuousClock.Instant) -> Double {
        let t = start.duration(to: .now).components
        return Double(t.seconds) + Double(t.attoseconds) * 1e-18
    }

    // Integrate at the same fixed step as the reference, independent of display refresh.
    private func push(out: Bool) async {
        let from = pull, to = out ? 8.0 : 0.0
        let start = ContinuousClock.now
        var shift = poses.map { $0.shift }, speed = [0.0, 0.0, 0.0]
        var previous = 0.0, step = 0
        func ease(_ t: Double) -> Double { (1 - cos(.pi * min(1, max(0,t)))) / 2 }
        func position(_ t: Double) -> Double { from + (to-from)*ease(t/(out ? 0.207 : 0.260)) }
        while !Task.isCancelled {
            let t = seconds(since: start)
            if t >= (out ? 0.86 : 0.56) { break }
            while step < Int(t*240) {
                step += 1
                let velocity = 240 * (position(Double(step)/240) - position(Double(step-1)/240))
                for i in 0..<3 {
                    let omega = 22 * (1 + 0.075 * Double(i-1))
                    speed[i] += velocity - previous
                    speed[i] -= (omega*omega*shift[i] + 1.02*omega*speed[i])/240
                    shift[i] += speed[i]/240
                }
                previous = velocity
            }
            pull = position(t)
            poses = (0..<3).map { DotPose(shift: shift[$0] * (out ? 1 : 1 - 0.42*ease(t/0.12)),
                                         stretch: min(0.10, abs(speed[$0])/700)) }
            do { try await Task.sleep(for: .milliseconds(16)) } catch { return }
        }
        pull = to
        poses = Array(repeating: DotPose(), count: 3)
    }

    // Rotation changes drawing only. Reserve the turned face's actual footprint.
    private struct TabFootprint: SwiftUI.Layout {
        var side: Bool

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let face = subviews[0].sizeThatFits(.unspecified)
            return side ? CGSize(width: face.height, height: face.width) : face
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            subviews[0].place(at: CGPoint(x: bounds.midX, y: bounds.midY),
                              anchor: .center, proposal: .unspecified)
        }
    }

    private struct Shoulder: Shape {
        var pull: Double
        func path(in rect: CGRect) -> Path {
            let end = rect.width
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x, y: y < 37 ? y - pull : y)
            }
            var p = Path()
            p.move(to: pt(0,44.5))
            p.addQuadCurve(to: pt(7,37), control: pt(7,44.5))
            p.addLine(to: pt(7,16))
            p.addQuadCurve(to: pt(17,6), control: pt(7,6))
            p.addLine(to: pt(end-17,6))
            p.addQuadCurve(to: pt(end-7,16), control: pt(end-7,6))
            p.addLine(to: pt(end-7,37))
            p.addQuadCurve(to: pt(end,44.5), control: pt(end-7,44.5))
            return p
        }
    }
}

extension EnvironmentValues {
    @Entry var springHighlight = false
    @Entry var springZoom = false
}

struct SpringCardStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.isFocused) private var focused
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        let active = hovered || focused || configuration.isPressed
        return configuration.label
            .environment(\.springHighlight, active)
            .environment(\.springZoom, active && !reduced)
            .animation(reduced ? nil : Theme.change(0.5), value: active)
            .onHover { hovered = $0 }
    }
}

struct BookSpine: View {
    @Environment(\.springHighlight) private var highlighted
    @Environment(\.springZoom) private var zoom
    var unrolled: Bool
    @Environment(AppModel.self) private var model
    var card: HomeCard
    var width: CGFloat
    var height: CGFloat

    var body: some View {
        let art = model.homeArt.card(for: card.piece.url)
        let label = min(302, max(242, height * 0.31 + 10))
        VStack(alignment: .leading, spacing: 0) {
            Text(card.number).font(Theme.serif(22)).foregroundStyle(highlighted ? Theme.red : Theme.ink)
                .frame(height: 44).padding(.leading, 12).padding(.top, 6)
            if let art, !art.pics.isEmpty {
                slices(art)
                    .frame(width: width, height: max(1, height - label - 90))
                    .mask(alignment: .top) {
                        Rectangle().scaleEffect(y: unrolled ? 1 : 0, anchor: .top)
                            .animation(.timingCurve(0.2, 0.7, 0.1, 1, duration: HomeMotion.unroll)
                                .delay(HomeMotion.unrollDelay(index: max(0, (Int(card.number) ?? 1) - 1))), value: unrolled)
                    }
                    .padding(.top, 14)
            } else if let pic = card.picture {
                StoredImage(url: pic.url, alt: "").frame(width: width, height: max(1, height - label - 76)).clipped()
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 3) {
                Text(card.piece.title).font(Theme.serif(width < 65 ? 14 : 17))
                    .foregroundStyle(highlighted ? Theme.red : Theme.ink)
                if width >= 69, let date = art?.when ?? monthLine(card.piece.date) {
                    SmallCapsLabel(text: date, color: highlighted ? Theme.red : Theme.grey)
                }
            }
            .frame(width: label, height: width, alignment: .leading)
            .rotationEffect(.degrees(-90))
            .frame(width: width, height: label)
            .padding(.bottom, 12)
        }
        .frame(width: width, height: height)
        .clipped()
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(card.piece.title)
        .accessibilityIdentifier("band-\(card.number)")
    }

    private func slices(_ art: HomeArt.Card) -> some View {
        let count = art.kind == .mosaic ? min(6, art.pics.count) : 1
        return GeometryReader { proxy in
            let size = CGSize(width: width, height: proxy.size.height / CGFloat(count))
            VStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { i in
                    PlacedPicture(pic: art.pics[i], second: art.kind == .layers && art.pics.count > 1 ? art.pics[1] : nil,
                                  placement: SliceFrame.book(art, index: i, w: size.width, h: size.height, hover: zoom), box: size)
                        .clipped()
                }
            }
        }
    }
}

extension View {
    func paperDeck() -> some View {
        background(Theme.paper)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.hair, lineWidth: 1).allowsHitTesting(false))
    }
}

/// Keep the button's hit area still while its paper slides out.
private struct TabPress: ButtonStyle {
    @Binding var pressed: Bool
    @Environment(\.isFocused) private var focused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.onChange(of: focused || configuration.isPressed, initial: true) {
            pressed = $1
        }
    }
}

private struct DotPose {
    var shift = 0.0
    var rise = 0.0
    var squash = 0.0
    var stretch = 0.0

    static func hop(_ t: Double, _ index: Int) -> Self {
        let u = (t - 0.10) / 0.58, q = (t - 0.68) / 0.25
        let high = [6.0, 5.7, 5.1][index]
        let rise = max(0, high * 4*u*(1-u), 0.96 * 4*q*(1-q))
        let squash = 0.15 * exp(-pow((t-0.68)/0.045, 2)) + 0.1 * exp(-pow((t-0.06)/0.035, 2))
        return Self(rise: rise, squash: squash)
    }
}

struct SpringClose: View {
    var close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var hovering = false
    @State private var folded = false
    @State private var closing = false

    var body: some View {
        Button {
            guard !closing else { return }
            if reduced { close(); return }
            closing = true
            withAnimation(.easeInOut(duration: 0.145), completionCriteria: .logicallyComplete) {
                folded = true
            } completion: { close() }
        } label: {
            ZStack {
                ForEach([-45, 45], id: \.self) { angle in
                    Capsule().fill(Theme.red).frame(width: folded ? 15.4 : 20, height: 1.5)
                        .rotationEffect(.degrees(folded ? 0 : Double(angle)))
                }
            }
            .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .task(id: hovering) {
            guard hovering, !reduced, !closing else { return }
            withAnimation(.easeInOut(duration: 0.143)) { folded = true }
            do { try await Task.sleep(for: .milliseconds(143)) } catch { }
            guard !closing else { return }
            withAnimation(.easeInOut(duration: 0.167)) { folded = false }
        }
    }
}
