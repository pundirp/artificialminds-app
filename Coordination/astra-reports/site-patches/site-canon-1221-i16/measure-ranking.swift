import AppKit
// macOS width proxy for existing labels and numeric values. No WebKit assumptions.
let samples = ["Shelf", "#", "Title", "Author", "Year", "Kind", "Predictive", "Preparation"]
var single = 0, double = 0, inline = 0, wide = 0
for root in [17.0, 17.5, 19.0] {
    for factor in [0.8, 1, 1.1, 1.2, 1.35, 1.6, 1.8, 2] {
        let rem = root * factor
        let label = NSFont.systemFont(ofSize: 0.75 * rem, weight: .semibold)
        let number = NSFont(name: "Iowan Old Style", size: 0.82 * rem) ?? NSFont.systemFont(ofSize: 0.82 * rem)
        let maxLabel = samples.map { ($0 as NSString).size(withAttributes: [.font:label]).width }.max()!
        let maxNumber = ("100%" as NSString).size(withAttributes: [.font:number]).width
        for width in 240...1400 {
            let w = min(Double(width),62 * rem)
            if w > 52 * rem { wide += 1; continue }
            let slot: Double
            if w <= 12 * rem {
                single += 1
                slot = w
            } else {
                slot = (w - 0.75 * rem) / 2
                if w >= 32 * rem { inline += 1 } else { double += 1 }
            }
            precondition(maxLabel <= (w >= 32 * rem ? 6 * rem : slot))
            precondition(maxNumber <= (w >= 32 * rem ? slot - 6.5 * rem : slot))
        }
    }
}
print("One column",single,"two columns",double,"inline labels",inline,"wide",wide)
