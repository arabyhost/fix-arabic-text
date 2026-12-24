// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "fix-arabic-text",
    platforms: [.iOS(.v13), .macOS(.v10_15), .tvOS(.v13), .watchOS(.v6)],
    products: [.library(name: "FixArabicText", targets: ["FixArabicText"])],
    targets: [
        .target(name: "FixArabicText"),
        .testTarget(name: "FixArabicTextTests", dependencies: ["FixArabicText"], resources: [.copy("cases.json")]),
    ]
)
