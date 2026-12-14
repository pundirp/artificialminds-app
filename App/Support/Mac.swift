import SwiftUI
import UIKit

/// The Mac app (Mac Catalyst, with the Mac idiom). Everything here is false or does nothing on the iPhone and the
/// iPad, so their app is unchanged.
enum Platform {
    /// True only in the Mac app.
    static let isMac: Bool = {
        #if targetEnvironment(macCatalyst)
        return true
        #else
        return false
        #endif
    }()

    /// The iPad or the Mac: where the large layouts are allowed (the window still has to be wide enough).
    @MainActor static var isLargeIdiom: Bool {
        let idiom = UIDevice.current.userInterfaceIdiom
        return idiom == .pad || idiom == .mac
    }
}

extension View {
    /// On the Mac, a faint tint behind a control while the pointer is over it, as the Mac's own toolbar buttons do,
    /// so a click target shows itself before the click. Nothing on the iPhone and the iPad.
    func macHover(cornerRadius: CGFloat = 8) -> some View {
        #if targetEnvironment(macCatalyst)
        return modifier(MacHover(cornerRadius: cornerRadius))
        #else
        return self
        #endif
    }
}

#if targetEnvironment(macCatalyst)
private struct MacHover: ViewModifier {
    var cornerRadius: CGFloat
    @State private var over = false

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).fill(Theme.ink.opacity(over ? 0.06 : 0)))
            .onHover { over = $0 }
    }
}

/// The Mac only: a picture as published, written to the Downloads folder as Safari's "Save Image to Downloads" does.
/// Needs the sandbox's Downloads entitlement (com.apple.security.files.downloads.read-write); in the sandbox the
/// container's Downloads folder is the user's own.
enum DownloadsFolder {
    static func write(_ data: Data, name: String, ext: String) throws -> URL {
        guard let dir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first else {
            throw CocoaError(.fileNoSuchFile)
        }
        // The picture's title as the file's name, without the characters a Mac file name cannot hold.
        let cleaned = name.components(separatedBy: CharacterSet(charactersIn: "/:\\")).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let stem = cleaned.isEmpty ? "Picture" : String(cleaned.prefix(120))
        let e = ext.isEmpty ? "jpg" : ext.lowercased()
        // Never over a file already there: "Title 2.jpg", "Title 3.jpg", as the Finder names copies.
        var url = dir.appendingPathComponent("\(stem).\(e)")
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = dir.appendingPathComponent("\(stem) \(n).\(e)")
            n += 1
        }
        try data.write(to: url, options: .withoutOverwriting)
        return url
    }
}
#endif
