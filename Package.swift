// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Almanac",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Almanac",
            path: "Sources/Almanac"
        )
    ]
)
