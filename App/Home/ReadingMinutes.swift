import Foundation
import AMCore

/// The minutes on Home's open card. The website's own number comes first (`minutes` in app.json, not published yet);
/// until then the count of the bundled page, made by tools/reading-minutes.py before a build. No number, no minutes.
enum ReadingMinutes {
    private struct File: Decodable { var minutes: [String: Int] }

    private static let bundled: [String: Int] =
        Bundle.main.url(forResource: "reading-minutes", withExtension: "json", subdirectory: "Starter")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? JSONDecoder().decode(File.self, from: $0) }?.minutes ?? [:]

    static func of(_ piece: Piece) -> Int? {
        guard piece.kind == .essay else { return nil }
        return piece.minutes ?? bundled[piece.url.absoluteString]
    }
}
