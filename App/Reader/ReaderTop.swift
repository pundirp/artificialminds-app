import Foundation

/// The way to the top of the open article for anything outside the reader, such as a row in the menu.
@MainActor
enum ReaderTop {
    private static var open: (owner: UUID, go: () -> Void)?

    /// An article is open.
    static var isOpen: Bool { open != nil }

    /// Scrolls the open article to its top and shows the bar. Nothing without an open article. A menu or a sheet over the
    /// article closes first.
    static func scroll() { open?.go() }

    static func opened(_ owner: UUID, go: @escaping () -> Void) { open = (owner, go) }
    static func closed(_ owner: UUID) { if open?.owner == owner { open = nil } }
}
