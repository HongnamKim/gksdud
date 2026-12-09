// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "gksdud",
    targets: [
        .target(name: "GksdudEngine"),
        .testTarget(name: "GksdudEngineTests", dependencies: ["GksdudEngine"]),
    ]
)
