// swift-tools-version: 6.0
// AMCore: everything in the Artificial Minds app that does not need Apple's UI frameworks.
// It builds and tests on Linux as well as on Apple platforms, so the logic can be checked anywhere.
// No dependencies: the technical design allows no third-party code in the app.
import PackageDescription

let package = Package(
    name: "AMCore",
    platforms: [.iOS("26.0"), .macOS("26.0")],
    products: [
        .library(name: "AMCore", targets: ["AMCore"]),
        // For the website's publish step: checks an app.json with the app's own code (Contract/SITE-SIDE.md).
        .executable(name: "am-index-check", targets: ["am-index-check"]),
    ],
    targets: [
        .target(name: "AMCore", exclude: ["Search/README.md"]),
        .executableTarget(name: "am-index-check", dependencies: ["AMCore"]),
        .testTarget(
            name: "AMCoreTests",
            dependencies: ["AMCore"],
            resources: [.copy("Fixtures")]
        ),
    ],
    swiftLanguageModes: [.v6]
)
