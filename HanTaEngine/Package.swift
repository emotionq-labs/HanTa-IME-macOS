// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HanTaEngine",
    platforms: [.macOS(.v13)],
    products: [.library(name: "HanTaEngine", targets: ["HanTaEngine"])],
    targets: [
        .target(name: "HanTaEngine"),
        .testTarget(name: "HanTaEngineTests", dependencies: ["HanTaEngine"]),
    ]
)
