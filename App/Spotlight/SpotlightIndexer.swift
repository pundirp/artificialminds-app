import CoreSpotlight
import UniformTypeIdentifiers
import AMCore

/// Puts essays, chapters, experiments, pictures and the gallery in Spotlight, from the index the
/// app has (outside/NOTES.md, 19 to 24). Each new index is diffed; withdrawn, held and retired items
/// are deleted by identifier. Thumbnails are the stored small pictures when the store has them.
final class SpotlightIndexer: Sendable {
    /// `report`, UI tests only: after indexing, the app asks its own Spotlight index for "Aldous" and
    /// reports the count, so a test can tell "not indexed" from "indexed but not shown on the home screen".
    func update(old: ContentIndex?, new: ContentIndex, report: (@Sendable (String) -> Void)? = nil) {
        let fresh = SpotlightCatalog.entries(new)
        let gone = old.map { SpotlightCatalog.deletions(old: SpotlightCatalog.entries($0), new: fresh) } ?? []
        let items = fresh.map(Self.item)
        let index = CSSearchableIndex.default()
        Task.detached(priority: .utility) {
            if !gone.isEmpty { try? await index.deleteSearchableItems(withIdentifiers: gone) }
            do {
                try await index.indexSearchableItems(items)
                report?("spotlight: indexed \(items.count) items")
            } catch {
                report?("spotlight: indexing failed: \(error.localizedDescription)")
            }
            if let report { Self.ask("Aldous", report: report) }
        }
    }

    /// Counts the app's own Spotlight items whose title holds `word`.
    static func ask(_ word: String, report: @escaping @Sendable (String) -> Void) {
        final class Found: @unchecked Sendable { var titles: [String] = [] }
        let found = Found()
        let context = CSSearchQueryContext()
        context.fetchAttributes = ["title"]
        let query = CSSearchQuery(queryString: "title == \"*\(word)*\"cd", queryContext: context)
        query.foundItemsHandler = { items in found.titles += items.compactMap { $0.attributeSet.title } }
        query.completionHandler = { error in
            let tail = error.map { " error: \($0.localizedDescription)" } ?? ""
            report("spotlight query \(word): \(found.titles.count) found \(found.titles.prefix(3))\(tail)")
        }
        query.start()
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
