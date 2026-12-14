// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "gksdud",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "GksdudEngine"),
        .target(name: "GksdudMac", dependencies: ["GksdudEngine"], swiftSettings: [.swiftLanguageMode(.v5)]),
        .executableTarget(
            name: "gksdud", dependencies: ["GksdudEngine", "GksdudMac"], swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "GksdudEngineTests", dependencies: ["GksdudEngine"]),
        .testTarget(
            name: "GksdudMacTests", dependencies: ["GksdudMac", "GksdudEngine"], swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
