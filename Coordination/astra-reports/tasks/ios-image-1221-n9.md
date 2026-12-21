# QA-074 · Picture failure wording

Astra / Gallery N9 · ios-image-1221-n9 · review requested

The SE firstLaunch A fixture serves HTML with HTTP 200 for Gallery picture 1 while picture 2 works. The viewer incorrectly requested a connection. The lead holds the native evidence. The repair uses the existing round 7 Words.didNotLoad in the viewer and Save to Photos when the server rejects the request, the response is invalid or empty, or image decoding fails. A working alternative still wins. Storage exhaustion has priority over response errors. A transport-only failure retains the existing connection line.

## Scope and dependencies

- astra/ios-image-1221-n9 at 7eb1cc9b31efd5e2991db8e766f5e8ca33299fcf, one commit above astra/ios-combined-1221-c21 at 3d9140ba734a401be7ce35a9c4a7330f60285b91.
- App/Viewer/PictureViewer.swift transferred from N2 after verifying identical file and ancestry. App/Support/StoredImage.swift also changed.
- Main dd24f65, candidate bdb1572 and N2 6bfde57 are ancestors of C21. C21 is 162 ahead of main with no missing changes. No conflicts. D18 confirmed the existing Fetcher error is retained. This classification relies on the existing NetError.other payload for invalid and empty responses. Keep these synchronized if Fetcher changes.

## Checks

Swift parser passed both files. Swift 6 isolated classification passed all 512 three-error combinations with stubs. The first invocation could not write the default compiler cache. An isolated temporary module cache resolved it. No native build, simulator, runner or UI action by this author. Independent review and interactive checks remain open.

For the SE fixture A at first launch, open picture 1 with all variants invalid and verify the line reads “This did not load.” Swipe to picture 2 and back. Also check a working stand-in, an offline missing image, storage exhaustion, and a failed full image during Save to Photos using a controlled fixture. Verify after relaunch. Do not grant Photos permissions or alter personal data for testing.

## Isolated replay

The following uses the published helper with local stand-ins for the error types and copy.

```swift
enum NetError: Error { case status(Int), other(String), offline }
enum StoreError: Error { case full }
enum Words { static let deviceFull = "F", didNotLoad = "R" }
/// A response that cannot supply a picture is different from a missing connection.
/// Keep the viewer and Save to Photos on the same failure wording.
enum PictureLoadFailure {
    case connection, response, full

    mutating func record(_ error: any Error) {
        // Storage failure takes priority across all attempted alternatives.
        switch error {
        case StoreError.full: self = .full
        case NetError.status(_), NetError.other("Invalid image response"), NetError.other("empty answer"):
            if self != .full { self = .response }
        default: break
        }
    }

    func message(fallback: String) -> String {
        switch self {
        case .full: Words.deviceFull
        case .response: Words.didNotLoad
        case .connection: fallback
        }
    }
}


let cases: [(any Error, String)] = [(StoreError.full,"F"),(NetError.status(404),"R"),(NetError.status(410),"R"),(NetError.status(503),"R"),(NetError.other("Invalid image response"),"R"),(NetError.other("empty answer"),"R"),(NetError.offline,"C"),(NetError.other("timeout"),"C")]
var checks = 0
for a in cases { for b in cases { for c in cases {
    let list = [a,b,c]
    var current = PictureLoadFailure.connection
    for (error,_) in list { current.record(error) }
    let results = list.map{$0.1}
    precondition(current.message(fallback:"C") == (results.contains("F") ? "F" : results.contains("R") ? "R" : "C"))
    checks += 1
}}}
print(checks)
```
