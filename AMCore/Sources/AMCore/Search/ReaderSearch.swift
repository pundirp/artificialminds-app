import Foundation

/// The native site map and Search share the website's punctuation equivalents.
/// Keep the original strings for display and for the reader's anchors.
public enum ReaderSearch {
    private static func punctuation(_ text: String) -> String {
        String(decoding: text.utf16.map { SearchText.same[$0] ?? $0 }, as: UTF16.self)
    }

    public static func matches(_ title: String, query: String) -> Bool {
        punctuation(title).localizedCaseInsensitiveContains(punctuation(query))
    }
}
