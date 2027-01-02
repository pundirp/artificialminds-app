/// A single fit decision for both the resting and expanded deck.
public struct HomeGeometry {
    public let margin, deck, introduction, book, expanded: Double
    public let columns: Bool

    public init(width: Double, height: Double, count: Int, largeText: Bool, tucked: Bool, selected: Bool, folder: Bool = true) {
        margin = width >= 1200 ? 32 : width >= 700 ? 24 : 12
        deck = max(0, width - 2 * margin)
        let panel = min(396, max(282, min(deck - 784, (deck * 0.30).rounded(.down))))
        let others = Double(max(0, count - 1))
        columns = count > 1 && !largeText && width > height && height >= 510
            && deck >= 44 + others * 45 + 300 && deck - panel >= 45 * Double(count)
        // Phones restore from the Menu, so even a wide phone has no empty tab gutter.
        let tab: Double = folder ? 44 : 0
        introduction = tucked ? tab : panel
        expanded = max(0, min(deck - tab - others * 45, (deck - tab) * 0.61))
        book = max(0, (deck - introduction - (selected ? expanded : 0)) / max(1, selected ? others : Double(count)))
    }
}
