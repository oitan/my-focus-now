// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MyFocusNow",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "MyFocusNow"),
        .testTarget(name: "MyFocusNowTests", dependencies: ["MyFocusNow"])
    ]
)
