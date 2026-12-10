import Foundation
import AMCore

/// Where the app and the widget keep things: the App Group container, so the widget reads what the
/// app has (technical design, section 1). Group name from the technical design, section 19.
enum AppPaths {
    static let appGroup = "group.org.artificial-minds.shared"

    static var container: URL {
        if let u = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) { return u }
        // Not signed with the group (a unit test host, an unsigned simulator build): the app's own folder.
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    }

    static var support: URL { container.appendingPathComponent("Library/Application Support/ArtificialMinds", isDirectory: true) }
    static var store: URL { support.appendingPathComponent("store", isDirectory: true) }
    static var index: URL { support.appendingPathComponent("index", isDirectory: true) }
    static var ledger: URL { support.appendingPathComponent("ledger.json") }
    static var places: URL { support.appendingPathComponent("places.json") }

    /// The copies bundled with the app (`Starter/`, refreshed from the live site at build time).
    static var starterIndex: Data? {
        Bundle.main.url(forResource: "app", withExtension: "json", subdirectory: "Starter").flatMap { try? Data(contentsOf: $0) }
    }
    /// Home's pictures, framing and title lines until the index carries them (tools/home-art.py).
    static var homeArt: HomeArt {
        Bundle.main.url(forResource: "home-art", withExtension: "json", subdirectory: "Starter")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? HomeArt.decode($0) } ?? HomeArt()
    }
    static var starterSearch: Data? {
        Bundle.main.url(forResource: "search-index", withExtension: "json", subdirectory: "Starter").flatMap { try? Data(contentsOf: $0) }
    }
}
