import SwiftUI
import UIKit
import AMCore

/// The cover's title, set as the page sets it (sitting 10): the page's font size, CSS line height, letter spacing and
/// `text-wrap: balance` where the page has it, each line's baseline where CSS puts it, so the hand-over moves nothing.
/// A line break in the text is a block of its own on the page, whose lines are balanced by themselves.
struct CoverTitle: UIViewRepresentable {
    var text: String
    var size: CGFloat
    var lineHeight: CGFloat
    var tracking: CGFloat
    /// The title's content box width on the page.
    var width: CGFloat
    var centered: Bool
    var balanced = true

    static func font(_ size: CGFloat) -> UIFont { UIFont(name: "Iowan Old Style", size: size) ?? .systemFont(ofSize: size) }

    /// CSS puts a line's baseline at top + (line-height − (ascent + descent)) / 2 + ascent; TextKit, with a fixed
    /// line height, at top + line-height − descent. `draw(with:)` ignores `.baselineOffset` (sitting 11: the title sat
    /// exactly that much high), so the drawing itself is moved down by the difference instead.
    var drop: CGFloat {
        let f = Self.font(size)
        return ((f.ascender - f.descender) - lineHeight) / 2
    }

    private var blocks: [String] { text.components(separatedBy: "\n") }

    private func attributed(_ text: String) -> NSAttributedString {
        let f = Self.font(size)
        let p = NSMutableParagraphStyle()
        p.minimumLineHeight = lineHeight
        p.maximumLineHeight = lineHeight
        p.alignment = centered ? .center : .left
        p.lineBreakMode = .byWordWrapping
        return NSAttributedString(string: text, attributes: [
            .font: f, .paragraphStyle: p, .kern: tracking,
            .foregroundColor: UIColor(red: 0x11 / 255, green: 0x11 / 255, blue: 0x11 / 255, alpha: 1),
        ])
    }

    private func lines(_ block: String, at w: CGFloat) -> Int {
        let r = attributed(block).boundingRect(with: CGSize(width: w, height: .greatestFiniteMagnitude),
                                          options: [.usesLineFragmentOrigin], context: nil)
        return max(1, Int((r.height / max(1, lineHeight)).rounded()))
    }

    /// `text-wrap: balance`: the narrowest width that keeps the line count the full width gives.
    private func setWidth(_ block: String) -> CGFloat {
        guard balanced, width > 0 else { return width }
        let n = lines(block, at: width)
        guard n > 1 else { return width }
        var lo = width / CGFloat(n), hi = width
        for _ in 0..<14 {
            let mid = (lo + hi) / 2
            if lines(block, at: mid) > n { lo = mid } else { hi = mid }
        }
        return ceil(hi)
    }

    /// How many lines the title takes.
    var lineCount: Int { blocks.reduce(0) { $0 + lines($1, at: setWidth($1)) } }

    /// Drawn from the top with the same layout that counted the lines (`boundingRect`, `.usesLineFragmentOrigin`).
    /// Sitting 11: a UILabel centred its text vertically, and on the iPhone it fitted the law essay's title on one
    /// line where this layout (and the page) needs two, so the title sat half a line low.
    final class TitleView: UIView {
        var blocks: [(text: NSAttributedString, x: CGFloat, y: CGFloat, width: CGFloat)] = []
        override init(frame: CGRect) {
            super.init(frame: frame)
            isOpaque = false
            backgroundColor = .clear
            contentMode = .redraw
            isAccessibilityElement = false
        }
        required init?(coder: NSCoder) { fatalError("not used") }
        override func draw(_ rect: CGRect) {
            for b in blocks {
                b.text.draw(with: CGRect(x: b.x, y: b.y, width: b.width, height: .greatestFiniteMagnitude),
                            options: [.usesLineFragmentOrigin], context: nil)
            }
        }
    }

    func makeUIView(context: Context) -> TitleView { TitleView(frame: .zero) }

    func updateUIView(_ v: TitleView, context: Context) {
        var y = drop
        v.blocks = blocks.map { block in
            let w = setWidth(block)
            defer { y += CGFloat(lines(block, at: w)) * lineHeight }
            return (attributed(block), centered ? (width - w) / 2 : 0, y, w)
        }
        v.setNeedsDisplay()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TitleView, context: Context) -> CGSize? {
        CGSize(width: width, height: CGFloat(lineCount) * lineHeight + abs(drop) + 8)   // room for the last line's descenders after the drop
    }
}

/// The cover's picture fades out at its edges where the page lays paper over them (CoverPlan.Soft).
struct SoftEdges: ViewModifier {
    var soft: CoverPlan.Soft?

    func body(content: Content) -> some View {
        if let soft {
            content
                .overlay {
                    LinearGradient(stops: soft.foot.map { .init(color: Theme.paper.opacity($0.paper), location: $0.at) }, startPoint: .bottom, endPoint: .top)
                }
                .mask {
                    // An inset shadow of paper is the picture seen through a smaller, blurred window.
                    Rectangle().padding(edge(0).spread).blur(radius: edge(0).blur / 2)
                        .mask { Rectangle().padding(edge(1).spread).blur(radius: edge(1).blur / 2) }
                }
        } else {
            content
        }
    }

    private func edge(_ k: Int) -> CoverPlan.Soft.Edge {
        guard let soft, k < soft.edges.count else { return .init(spread: 0, blur: 0) }
        return soft.edges[k]
    }
}
