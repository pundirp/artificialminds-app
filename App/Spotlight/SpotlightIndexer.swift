import CoreSpotlight
import UniformTypeIdentifiers
import AMCore

/// Puts essays, chapters, experiments, pictures and the gallery in Spotlight, from the index the
/// app has (outside/NOTES.md, 19 to 24). Each new index is diffed; withdrawn, held and retired items
/// are deleted by identifier. Thumbnails are the stored small pictures when the store has them.
final class SpotlightIndexer: Sendable {
    func update(old: ContentIndex?, new: ContentIndex) {
        let fresh = SpotlightCatalog.entries(new)
        let gone = old.map { SpotlightCatalog.deletions(old: SpotlightCatalog.entries($0), new: fresh) } ?? []
        let items = fresh.map(Self.item)
        let index = CSSearchableIndex.default()
        Task.detached(priority: .utility) {
            if !gone.isEmpty { try? await index.deleteSearchableItems(withIdentifiers: gone) }
            try? await index.indexSearchableItems(items)
        }
    }

    static func item(_ e: SpotlightEntry) -> CSSearchableItem {
        let a = CSSearchableItemAttributeSet(contentType: .content)
        a.title = e.title
        a.contentDescription = e.line
        if let hidden = e.hiddenText { a.textContent = hidden }   // searched, not shown
        a.contentURL = e.url
        a.thumbnailURL = nil   // UNCHECKED: a file URL of the stored small picture goes here once the store exposes paths by address.
        return CSSearchableItem(uniqueIdentifier: e.id, domainIdentifier: e.domain.rawValue, attributeSet: a)
    }
}
