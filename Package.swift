// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MemPressureBar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "MemPressureBar",
            path: "Sources/MemPressureBar",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
