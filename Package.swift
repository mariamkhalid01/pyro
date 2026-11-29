// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "Pyro", platforms: [.macOS(.v13)], targets: [.executableTarget(name: "Pyro", resources: [.copy("Art")])])
