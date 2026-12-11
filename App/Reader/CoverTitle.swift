import SwiftUI
import UIKit

/// The cover's title, set as the page sets it (sitting 10): the page's font size, CSS line height, letter spacing and
/// `text-wrap: balance`, each line's baseline where CSS puts it, so the hand-over moves nothing.
struct CoverTitle: UIViewRepresentable {
    var text: String
    var size: CGFloat
    var lineHeight: CGFloat
    var tracking: CGFloat
    /// The title's content box width on the page.
    var width: CGFloat
    var centered: Bool

    static func font(_ size: CGFloat) -> UIFont { UIFont(name: "Iowan Old Style", size: size) ?? .systemFont(ofSize: size) }

    /// CSS puts a line's baseline at top + (line-height − (ascent + descent)) / 2 + ascent; TextKit, with a fixed
    /// line height, at top + line-height − descent. The baseline offset is the difference.
    func attributed() -> NSAttributedString {
        let f = Self.font(size)
        let p = NSMutableParagraphStyle()
        p.minimumLineHeight = lineHeight
        p.maximumLineHeight = lineHeight
        p.alignment = centered ? .center : .left
        p.lineBreakMode = .byWordWrapping
        let offset = (lineHeight - (f.ascender - f.descender)) / 2
        return NSAttributedString(string: text, attributes: [
            .font: f, .paragraphStyle: p, .kern: tracking, .baselineOffset: offset,
            .foregroundColor: UIColor(red: 0x11 / 255, green: 0x11 / 255, blue: 0x11 / 255, alpha: 1),
        ])
    }

    func lines(at w: CGFloat) -> Int {
        let r = attributed().boundingRect(with: CGSize(width: w, height: .greatestFiniteMagnitude),
                                          options: [.usesLineFragmentOrigin], context: nil)
        return max(1, Int((r.height / max(1, lineHeight)).rounded()))
    }

    /// `text-wrap: balance`: the narrowest width that keeps the line count the full width gives.
    var balancedWidth: CGFloat {
        guard width > 0 else { return width }
        let n = lines(at: width)
        guard n > 1 else { return width }
        var lo = width / CGFloat(n), hi = width
        for _ in 0..<14 {
            let mid = (lo + hi) / 2
            if lines(at: mid) > n { lo = mid } else { hi = mid }
        }
        return ceil(hi)
    }

    var height: CGFloat { CGFloat(lines(at: balancedWidth)) * lineHeight }

    func makeUIView(context: Context) -> UILabel {
        let l = UILabel()
        l.numberOfLines = 0
        l.lineBreakMode = .byWordWrapping
        l.backgroundColor = .clear
        l.isAccessibilityElement = false
        return l
    }

    func updateUIView(_ l: UILabel, context: Context) {
        l.attributedText = attributed()
        l.preferredMaxLayoutWidth = balancedWidth
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UILabel, context: Context) -> CGSize? {
        CGSize(width: balancedWidth, height: height)   // placed in the box by the caller (left or centred)
    }
}
