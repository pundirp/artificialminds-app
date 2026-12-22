import Foundation

/// Repair a partial offline store from Starter after Fetcher has removed missing image mappings.
/// Only read files needed by the current catalog. Never reseed optional downloads.
public enum StarterRecovery {
    public static func images(index: ContentIndex, art: HomeArt, ledger: Ledger,
                              read: (Set<String>) -> [(url: URL, data: Data)]) -> [(url: URL, data: Data)] {
        var missing = Set<String>()
        func consider(_ url: URL) {
            let key = SiteURL.key(url)
            if ledger.files[key] == nil { missing.insert(key) }
        }
        for piece in index.pieces where piece.status.isShown {
            guard let card = art.card(for: piece.url) else { continue }
            // Latest can use a separate card image for this piece, for example a
            // composite drawing where Home layers two individual illustrations.
            if let thumbnail = piece.card?.url { consider(thumbnail) }
            for picture in card.pics { consider(picture.url) }
        }
        for picture in index.pictures where TodaysPicture.isShown(picture, in: index) {
            consider(picture.smallFile)
        }
        // A size-less picture uses its original as its thumbnail. An original can also
        // share an address with another entry. Neither is a Starter repair candidate.
        guard !missing.isEmpty else { return [] }
        for picture in index.pictures { missing.remove(SiteURL.key(picture.file)) }
        guard !missing.isEmpty else { return [] }
        let expected = IndexHashes.table(for: index)
        return read(missing).filter { file in
            let key = SiteURL.key(file.url)
            guard missing.contains(key) else { return false }
            guard let hash = expected[key] else { return true }
            return SHA256Hex.hash(file.data) == hash
        }
    }
}
