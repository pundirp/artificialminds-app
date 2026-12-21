import XCTest
@testable import AMCore

/// Step 4, F21: the viewer shows the gallery's small copy at once while the large picture comes. `localFile` reads a
/// copy on the device and never the network.
final class LocalFileTests: XCTestCase {

    func testLocalFileReadsTheDeviceAndNeverTheNetwork() async throws {
        let net = FakeNetwork()
        let f = Fetcher(client: net, store: try FileStore(root: tempDir()))
        let small = URL(string: "https://artificial-minds.org/stillpoint/images/x-400.webp")!
        let large = URL(string: "https://artificial-minds.org/stillpoint/images/x-1200.webp")!
        _ = await f.seed([(small, ImageFixtures.webP)])
        let got = await f.localFile(small)
        XCTAssertEqual(got?.data, ImageFixtures.webP)
        let none = await f.localFile(large)
        XCTAssertNil(none, "a file the device lacks is not fetched")
        let asked = await net.requests()
        XCTAssertTrue(asked.isEmpty, "no request was made")
    }

    func testABundledFileIsLocal() async throws {
        let dir = tempDir()
        let file = dir.appendingPathComponent("p.webp")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try ImageFixtures.otherWebP.write(to: file)
        let u = URL(string: "https://artificial-minds.org/a/p.webp")!
        let f = Fetcher(client: FakeNetwork(), store: try FileStore(root: tempDir()),
                        bundle: [SiteURL.key(u): BundledFile(file: file, hash: "h")])
        let got = await f.localFile(u)
        XCTAssertEqual(got?.data, ImageFixtures.otherWebP)
    }

    /// Every gallery picture's small copy is among the files a first launch puts on the device (Starter/files), so
    /// the viewer's stand-in is there for any picture the widget can open.
    func testEveryGallerySmallCopyIsBundled() throws {
        let dir = StarterTests.starter.appendingPathComponent("files")
        let m = try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent("manifest.json"))) as! [String: Any]
        let files = m["files"] as! [String: String]
        let keys = Set(files.keys.compactMap { URL(string: $0).map(SiteURL.key) })
        let index = try IndexDecoder.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json")))
        XCTAssertGreaterThan(index.pictures.count, 90)
        let missing = index.pictures.filter { !keys.contains(SiteURL.key($0.smallFile)) }.map(\.id)
        XCTAssertEqual(missing, [], "small copies not bundled")
    }
}
