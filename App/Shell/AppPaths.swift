import Foundation
import AMCore

/// Where the app and the widget keep things: the App Group container, so the widget reads what the
/// app has (technical design, section 1). Group name from the technical design, section 19.
enum AppPaths {
    static let appGroup = "group.org.artificial-minds.shared"

    /// UI tests only: `-uiTestingFirstLaunch` is a first launch of a build with nothing bundled, in an empty folder.
    static let firstLaunch = TestSwitch.firstLaunch
    static let firstLaunchFolder = FileManager.default.temporaryDirectory.appendingPathComponent("first-launch-\(UUID().uuidString)")

    /// UI tests only: `-uiTestingFreshFolder` is a first launch with the bundle as shipped, in an empty folder.
    static let freshFolder = TestSwitch.freshFolder

    static var container: URL {
        if firstLaunch || freshFolder { return firstLaunchFolder }
        if let u = groupFolder { return u }
        // Not signed with the group (a unit test host, an unsigned simulator build): the app's own folder.
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    }

    /// The App Group's folder, when the app may write in it. On the Mac the system names the group's folder even for
    /// a build not signed with the group, and the sandbox then refuses every write there: CI's ad hoc test build
    /// kept nothing, and every kept essay asked for a connection (run 49425760922). There the folder counts only
    /// once a folder can be made in it.
    private static let groupFolder: URL? = {
        guard let u = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) else { return nil }
        #if targetEnvironment(macCatalyst)
        let probe = u.appendingPathComponent("Library/Application Support", isDirectory: true)
        guard (try? FileManager.default.createDirectory(at: probe, withIntermediateDirectories: true)) != nil,
              FileManager.default.isWritableFile(atPath: probe.path) else { return nil }
        #endif
        return u
    }()

    static var support: URL { container.appendingPathComponent("Library/Application Support/ArtificialMinds", isDirectory: true) }
    static var store: URL { support.appendingPathComponent("store", isDirectory: true) }
    static var index: URL { support.appendingPathComponent("index", isDirectory: true) }
    static var ledger: URL { support.appendingPathComponent("ledger.json") }
    static var places: URL { support.appendingPathComponent("places.json") }

    /// The copies bundled with the app (`Starter/`, refreshed from the live site at build time).
    static var starterIndex: Data? {
        if firstLaunch { return nil }
        return Bundle.main.url(forResource: "app", withExtension: "json", subdirectory: "Starter").flatMap { try? Data(contentsOf: $0) }
    }
    /// The files bundled for a first launch with no connection (tools/bundle-files.py): address and data.
    static var starterFiles: [(url: URL, data: Data)] {
        guard !firstLaunch,
              let dir = Bundle.main.url(forResource: "files", withExtension: nil, subdirectory: "Starter"),
              let m = try? Data(contentsOf: dir.appendingPathComponent("manifest.json")),
              let o = try? JSONSerialization.jsonObject(with: m) as? [String: Any],
              let files = o["files"] as? [String: String] else { return [] }
        return files.compactMap { address, name in
            guard let u = URL(string: address), let d = try? Data(contentsOf: dir.appendingPathComponent(name)) else { return nil }
            return (u, d)
        }
    }

    /// Every page the app opens and the files it loads, carried in the app (Pages/, tools/bundle-pages.py),
    /// served read-only from the bundle (sitting 14). None under the first-launch test switch.
    static var bundledPages: [String: BundledFile] {
        guard !firstLaunch, let dir = Bundle.main.url(forResource: "Pages", withExtension: nil) else { return [:] }
        return BundledFile.manifest(in: dir)
    }

    /// The bytes of every file the app carries in Pages/ (the size key only: no file timestamps are read).
    static func carriedBytes() -> Int {
        guard !firstLaunch, let dir = Bundle.main.url(forResource: "Pages", withExtension: nil),
              let e = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        var n = 0
        for case let u as URL in e { n += (try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0 }
        return n
    }

    /// Home's pictures, framing and title lines until the index carries them (tools/home-art.py).
    static var homeArt: HomeArt {
        Bundle.main.url(forResource: "home-art", withExtension: "json", subdirectory: "Starter")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? HomeArt.decode($0) } ?? HomeArt()
    }
    static var starterSearch: Data? {
        if firstLaunch { return nil }
        return Bundle.main.url(forResource: "search-index", withExtension: "json", subdirectory: "Starter").flatMap { try? Data(contentsOf: $0) }
    }
}
