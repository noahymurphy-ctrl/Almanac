// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Almanac",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "Almanac",
            path: "Sources/Almanac",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
