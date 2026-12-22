/// Settings' sizes, made so that the rows add up to the line under them. The gallery's row holds its full-size
/// pictures once they are kept. Everything else on the device is the first row's: the pages with their files, and the
/// small pictures and search text the app keeps by itself.
public struct DeviceSizes: Sendable, Equatable {
    /// Bytes, each rounded as it is shown.
    public let essays: Int
    public let gallery: Int
    public var total: Int { essays + gallery }

    /// - Parameters:
    ///   - stored: every byte in the store.
    ///   - galleryStored: the bytes of the gallery's full-size pictures in the store.
    ///   - galleryKept: the reader asked to keep the gallery, so its row owns those bytes, also while they arrive.
    public init(carried: Int, stored: Int, galleryStored: Int, galleryKept: Bool) {
        let own = galleryKept ? min(max(0, galleryStored), max(0, stored)) : 0
        essays = Self.shown(max(0, carried) + max(0, stored) - own)
        gallery = Self.shown(own)
    }

    /// Whole megabytes, as Words.megabytes shows them from 10 MB, or tenths under that.
    static func shown(_ bytes: Int) -> Int {
        let unit = bytes < 9_950_000 ? 100_000 : 1_000_000
        return Int((Double(bytes) / Double(unit)).rounded()) * unit
    }
}
