#if DEBUG
import AMCore
import Foundation

/// UI tests only: `-uiTestingEditedPage <address> <edits>`. The app carries one of its pages in other words, under another
/// hash in the bundle and in the index, as after an update that brought a changed article. The edits are a list in JSON
/// of pairs [old text, new text]; each changes the first place in the page's file that has the old text.
enum EditedPage {
    struct Page { let key: String, old: String, file: BundledFile }

    static let page: Page? = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-uiTestingEditedPage"), i + 2 < a.count, let address = URL(string: a[i + 1]),
              let edits = try? JSONDecoder().decode([[String]].self, from: Data(a[i + 2].utf8)),
              let folder = Bundle.main.url(forResource: "Pages", withExtension: nil),
              let carried = BundledFile.manifest(in: folder)[SiteURL.key(address)],
              var text = try? String(contentsOf: carried.file, encoding: .utf8) else { return nil }
        for edit in edits where edit.count == 2 {
            guard let place = text.range(of: edit[0]) else { return nil }
            text.replaceSubrange(place, with: edit[1])
        }
        let data = Data(text.utf8), hash = SHA256Hex.hash(data)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("edited-\(hash).html")
        guard (try? data.write(to: file)) != nil else { return nil }
        return Page(key: SiteURL.key(address), old: carried.hash, file: BundledFile(file: file, hash: hash))
    }()

    static func put(into pages: [String: BundledFile]) -> [String: BundledFile] {
        guard let page else { return pages }
        return pages.merging([page.key: page.file]) { _, new in new }
    }

    static func put(into index: Data?) -> Data? {
        guard let page, let index, let text = String(data: index, encoding: .utf8) else { return index }
        return Data(text.replacingOccurrences(of: page.old, with: page.file.hash).utf8)
    }
}
#endif
