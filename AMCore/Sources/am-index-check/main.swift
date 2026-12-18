import Foundation
import AMCore

// Checks a published site folder's app.json with the app's own index code (AMCore SiteCheck), before it goes live.
// Usage: swift run --package-path AMCore am-index-check SITE_FOLDER [--previous LIVE_APP_JSON]
// SITE_FOLDER is the folder exactly as it will be published, with app.json at its top. Exit status 0: an installed app
// reads the file and every hash matches; 1: a fault (each printed on a FAIL line); 2: wrong arguments.

var args = Array(CommandLine.arguments.dropFirst())
var previousPath: String?
if let i = args.firstIndex(of: "--previous"), i + 1 < args.count {
    previousPath = args[i + 1]
    args.removeSubrange(i...(i + 1))
}
guard args.count == 1 else {
    print("usage: am-index-check SITE_FOLDER [--previous LIVE_APP_JSON]")
    exit(2)
}
let folder = URL(fileURLWithPath: args[0], isDirectory: true)
guard let data = try? Data(contentsOf: folder.appendingPathComponent("app.json")) else {
    print("FAIL no app.json in the folder")
    exit(1)
}
let previous = previousPath.flatMap { try? Data(contentsOf: URL(fileURLWithPath: $0)) }
let report = SiteCheck.run(index: data, previous: previous) { url in
    guard url.host == "artificial-minds.org" else { return nil }
    let path = url.path.split(separator: "/").map(String.init).joined(separator: "/")
    return try? Data(contentsOf: folder.appendingPathComponent(path.isEmpty ? "index.html" : path))
}
for n in report.notes { print("note " + n) }
for f in report.failures { print("FAIL " + f) }
print(report.ok ? "OK: installed apps read this app.json, and every hash matches the published bytes" : "STOPPED: \(report.failures.count) fault(s)")
exit(report.ok ? 0 : 1)
