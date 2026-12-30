// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Conduit",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ConduitCore", resources: [.copy("Profiles")]),
        .executableTarget(name: "Conduit", dependencies: ["ConduitCore"]),
        .testTarget(name: "ConduitCoreTests", dependencies: ["ConduitCore"])
    ]
)
