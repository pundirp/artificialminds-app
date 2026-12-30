import Foundation

/// The words for Search that belong to the newest list, a file of their own on the site. The connection can go between the list and the words, and the
/// app can be quit there. The site then says of its list alone that nothing is new. So a small file beside the kept words holds that they are
/// still to come, from the moment the list is in until they are kept, or until the site has answered that it has none that can be read.
@MainActor
public final class WordsForSearch {
    public enum Answer {
        case came(SearchIndex, Data)
        /// The site has none that can be read, or another list has come in the meantime.
        case nothing
        case noConnection(Error)
    }

    public static let address = SiteURL.root.appendingPathComponent("search-index.json")

    let client: any HTTPClient
    let folder: URL
    /// Whether an error says that the connection is gone.
    let isLost: @MainActor (Error) -> Bool

    public init(client: any HTTPClient, folder: URL, isLost: @escaping @MainActor (Error) -> Bool) {
        self.client = client; self.folder = folder; self.isLost = isLost
    }

    private var debt: URL { folder.appendingPathComponent("search-owed") }
    public private(set) var owed: Bool {
        get { FileManager.default.fileExists(atPath: debt.path) }
        set { if newValue { try? Data().write(to: debt) } else { try? FileManager.default.removeItem(at: debt) } }
    }

    /// A newer list has come: its words are still to come.
    public func aListCame() { owed = true }

    /// Asks the site. `isStillTheList`: whether the list they were asked for is still the newest.
    public func ask(isStillTheList: @MainActor () -> Bool) async -> Answer {
        let request = HTTPRequest(url: Self.address), r: HTTPResponse
        do { r = try await client.send(request) } catch {
            if isLost(error) { return .noConnection(error) }
            owed = false
            return .nothing
        }
        guard isStillTheList() else { return .nothing }
        guard r.status == 200, let words = try? SearchIndex.decode(r.body) else {
            if SiteSignal.ends(request, r) { owed = false }          // a hotel's sign-in page does not
            return .nothing
        }
        return .came(words, r.body)
    }

    /// The words that came go into Search now.
    public func keep(_ body: Data) {
        try? body.write(to: folder.appendingPathComponent("search-index.json"), options: .atomic)
        owed = false
    }
}
