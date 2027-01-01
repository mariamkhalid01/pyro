// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Pyro",
    platforms: [.macOS(.v14)],
    targets: [
        // Logic with no UI, so it can be tested without launching the app.
        .target(name: "PyroCore"),
        .executableTarget(name: "Pyro", dependencies: ["PyroCore"], resources: [.copy("Art")]),
        .testTarget(name: "PyroCoreTests", dependencies: ["PyroCore"]),
    ]
)
