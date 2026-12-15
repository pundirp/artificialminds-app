import Foundation
#if canImport(Glibc)
import Glibc
#endif

public enum StoreError: Error, Sendable, Equatable {
    /// The device is full. Keeping stops and Settings says "Not enough space on this device."
    case full
    case io(String)
}

/// Files kept on the device, named by their SHA-256 (technical design, section 8).
///
/// Lives in the App Group container under Application Support so the widget reads what the app
/// keeps. The folder is excluded from backup, and the mark is set again after each write because
/// a rename can lose it. Writes go to a temporary file first and are renamed into place, so a file
/// under a hash name is always whole.
public final class FileStore: Sendable {
    public let root: URL
    var files: URL { root.appendingPathComponent("files", isDirectory: true) }
    var temp: URL { root.appendingPathComponent("tmp", isDirectory: true) }

    public init(root: URL) throws {
        self.root = root
        do {
            for dir in [root, root.appendingPathComponent("files"), root.appendingPathComponent("tmp")] {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            }
        } catch { throw StoreError.io(String(describing: error)) }
        Self.excludeFromBackup(root)
    }

    public func path(for hash: String) -> URL { files.appendingPathComponent(hash) }

    /// Only a content hash (64 lower-case hex characters) names a file here, so a name from the
    /// ledger such as "../x" can never reach outside the store folder.
    static func isHash(_ name: String) -> Bool {
        name.utf8.count == 64 && name.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
    }

    public func has(_ hash: String) -> Bool {
        Self.isHash(hash) && FileManager.default.fileExists(atPath: path(for: hash).path)
    }

    public func data(_ hash: String) -> Data? {
        guard Self.isHash(hash) else { return nil }
        return try? Data(contentsOf: path(for: hash))
    }

    /// Keeps `data` and returns its real hash. When `expected` is given and differs, the file is
    /// still kept, under its real hash (the next index settles which is right).
    @discardableResult
    public func put(_ data: Data) throws -> String {
        let hash = SHA256Hex.hash(data)
        if has(hash) { return hash }
        let tmp = temp.appendingPathComponent(UUID().uuidString)
        do {
            try data.write(to: tmp)
            // rename(2) replaces a file already under this name in one step (its bytes are the same, as the name is
            // their hash). FileManager.moveItem refuses an existing file instead, and a remove of the same hash landing
            // between that refusal and a second look made `put` throw for bytes it could keep (SAN-5).
            if rename(tmp.path, path(for: hash).path) != 0 {
                throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
            }
        } catch {
            try? FileManager.default.removeItem(at: tmp)
            if Self.isDiskFull(error) { throw StoreError.full }
            throw StoreError.io(String(describing: error))
        }
        Self.excludeFromBackup(root)
        return hash
    }

    public func remove(_ hash: String) {
        guard Self.isHash(hash) else { return }
        try? FileManager.default.removeItem(at: path(for: hash))
    }

    public func allHashes() -> Set<String> {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: files.path)) ?? []
        return Set(names.filter(Self.isHash))
    }

    public func size(of hashes: Set<String>? = nil) -> Int {
        // The size key only: no file timestamp APIs, so the privacy manifest declares no reason for them.
        (hashes ?? allHashes()).filter(Self.isHash).reduce(0) { total, h in
            total + ((try? path(for: h).resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
    }

    /// Clears half-written files left by a crash.
    public func sweepTemporary() {
        for name in (try? FileManager.default.contentsOfDirectory(atPath: temp.path)) ?? [] {
            try? FileManager.default.removeItem(at: temp.appendingPathComponent(name))
        }
    }

    static func excludeFromBackup(_ url: URL) {
        #if canImport(Darwin)
        var u = url
        var v = URLResourceValues()
        v.isExcludedFromBackup = true
        try? u.setResourceValues(v)
        #endif
    }

    static func isDiskFull(_ error: Error) -> Bool {
        let ns = error as NSError
        if ns.domain == NSCocoaErrorDomain && ns.code == NSFileWriteOutOfSpaceError { return true }
        if ns.domain == NSPOSIXErrorDomain && ns.code == Int(ENOSPC) { return true }
        if let u = ns.userInfo[NSUnderlyingErrorKey] as? NSError { return isDiskFull(u) }
        return false
    }
}
