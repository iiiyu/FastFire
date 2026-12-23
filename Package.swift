// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FastFire",
    platforms: [.macOS(.v14)],
    targets: [
        // Feature logic and system services. No views.
        .target(name: "FastFireCore"),
        // The launcher panel: AppKit views and their view model.
        .target(name: "FastFireUI", dependencies: ["FastFireCore"]),
        // Composition root.
        .executableTarget(name: "FastFire", dependencies: ["FastFireCore", "FastFireUI"]),
        .testTarget(name: "FastFireCoreTests", dependencies: ["FastFireCore"]),
        .testTarget(name: "FastFireUITests", dependencies: ["FastFireUI"]),
    ]
)
