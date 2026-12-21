import Foundation

/// Tiny decodable images for tests that exercise real image storage and delivery.
enum ImageFixtures {
    static let webP = Data(base64Encoded: "UklGRiIAAABXRUJQVlA4IBYAAAAwAQCdASoBAAEADsD+JaQAA3AAAAAA")!
    static let otherWebP = Data(base64Encoded: "UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==")!
    static let wideWebP = Data(base64Encoded: "UklGRhoAAABXRUJQVlA4TA0AAAAvAQAAEAcQERGIiP4HAA==")!

    /// A PNG with a tEXt comment containing url(not-a-file.png), which must never become a dependency.
    static let pngWithCSSComment = Data(base64Encoded:
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAbdEVYdENvbW1lbnQAdXJsKG5vdC1hLWZpbGUucG5nKXtQF1EAAAAASUVORK5CYII=")!
}
