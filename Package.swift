// swift-tools-version: 5.9
import PackageDescription

var targets: [Target] = [
    .target(name: "KeyraCore"),
    .testTarget(name: "KeyraCoreTests", dependencies: ["KeyraCore"]),
]
var products: [Product] = [.library(name: "KeyraCore", targets: ["KeyraCore"])]

// The app needs SwiftUI, CoreMIDI and AVFoundation; the core also builds on Linux.
#if os(macOS)
targets.append(.executableTarget(name: "Keyra", dependencies: ["KeyraCore"]))
products.append(.executable(name: "Keyra", targets: ["Keyra"]))
#endif

let package = Package(
    name: "Keyra",
    platforms: [.macOS(.v14)],
    products: products,
    targets: targets
)
