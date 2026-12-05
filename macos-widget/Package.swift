// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PinkmodoroWidget",
    platforms: [.macOS(.v13)], // pure AppKit; 13+ kept for the existing build setup
    targets: [
        .executableTarget(
            name: "PinkmodoroWidget",
            path: "Sources/PinkmodoroWidget"
        )
    ]
)
