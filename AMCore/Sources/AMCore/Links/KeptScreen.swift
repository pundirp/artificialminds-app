import Foundation

extension LinkRouter {
    /// Resolve an automatic return against this index. A saved screen may only reopen
    /// in its original presenter. In particular, never follow an outside link on launch.
    public func keptScreen(_ key: String, lastPicture: String?) -> Route? {
        let parts = key.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[1].isEmpty else { return nil }
        let id = String(parts[1])
        if parts[0] == "picture" {
            // Swiping can change the picture without changing the original presentation key.
            for candidate in [lastPicture, id].compactMap({ $0 }) {
                guard !index.retired.contains(where: { $0.id == candidate }),
                      index.pictures.contains(where: { $0.id == candidate && $0.retired == nil }) else { continue }
                return .picture(id: candidate)
            }
            return nil
        }

        // About and the privacy policy: pages of the site with no piece of their own.
        if parts[0] == "page" {
            guard let url = URL(string: id), case .sitePage(let page) = route(url) else { return nil }
            return .sitePage(page)
        }

        guard let piece = index.pieces.first(where: { $0.id == id }), piece.status.isShown else { return nil }
        let target = route(for: piece, fragment: nil)
        switch (parts[0], target) {
        case ("reader", .reader), ("experiment", .experiment): return target
        default: return nil
        }
    }
}
