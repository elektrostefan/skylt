// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SpaceOverlay",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "SpaceOverlay",
            path: "Sources/SpaceOverlay"
        )
    ]
)
