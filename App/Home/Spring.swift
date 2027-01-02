import SwiftUI
import AMCore

/// The same label and pair of shoulders, turned onto the left edge of a bookshelf.
struct IntroductionTab: View {
    var side: Bool
    var restore: () -> Void

    var body: some View {
        Button(action: restore) {
            TabFootprint(side: side) {
                HStack(spacing: 12) {
                    if !side { dots }
                    SmallCapsLabel(text: "Introduction", color: Theme.ink)
                        .fixedSize()
                    if side { dots.rotationEffect(.degrees(90)) }
                }
                .padding(.horizontal, 23)
                .padding(.top, 6)
                .frame(minWidth: 162, minHeight: 44)
                .background {
                    Shoulder().fill(Theme.paper)
                    Shoulder().stroke(Theme.hair, lineWidth: 1)
                }
                .overlay(alignment: .bottom) {
                    // Cover only the seam between the two shoulders.
                    Rectangle().fill(Theme.paper).frame(height: 2)
                        .padding(.horizontal, 1).offset(y: 1)
                }
                .rotationEffect(.degrees(side ? -90 : 0))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Introduction")
        .accessibilityIdentifier("intro-restore")
    }

    private var dots: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { _ in Circle().fill(Theme.red).frame(width: 4, height: 4) }
        }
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
        func path(in rect: CGRect) -> Path {
            let end = rect.width
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x, y: y)
            }
            var p = Path()
            p.move(to: pt(0,44))
            p.addQuadCurve(to: pt(7,37), control: pt(7,44))
            p.addLine(to: pt(7,16))
            p.addQuadCurve(to: pt(17,6), control: pt(7,6))
            p.addLine(to: pt(end-17,6))
            p.addQuadCurve(to: pt(end-7,16), control: pt(end-7,6))
            p.addLine(to: pt(end-7,37))
            p.addQuadCurve(to: pt(end,44), control: pt(end-7,44))
            return p
        }
    }
}

struct BookSpine: View {
    @Environment(AppModel.self) private var model
    var card: HomeCard
    var width: CGFloat
    var height: CGFloat

    var body: some View {
        let art = model.homeArt.card(for: card.piece.url)
        let label = min(302, max(242, height * 0.31 + 10))
        VStack(alignment: .leading, spacing: 0) {
            Text(card.number).font(Theme.serif(22)).foregroundStyle(Theme.ink)
                .frame(height: 44).padding(.leading, 12).padding(.top, 6)
            if let art, !art.pics.isEmpty {
                slices(art)
                    .frame(width: width, height: max(1, height - label - 90))
                    .padding(.top, 14)
            } else if let pic = card.picture {
                StoredImage(url: pic.url, alt: "").frame(width: width, height: max(1, height - label - 76)).clipped()
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 3) {
                Text(card.piece.title).font(Theme.serif(width < 65 ? 14 : 17))
                    .foregroundStyle(Theme.ink)
                if width >= 69, let date = art?.when ?? monthLine(card.piece.date) {
                    SmallCapsLabel(text: date)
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
                                  placement: SliceFrame.book(art, index: i, w: size.width, h: size.height), box: size)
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
