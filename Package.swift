// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "WorkTimer",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "WorkTimer", targets: ["WorkTimer"])],
    targets: [
        .target(name: "WorkTimerCore"),
        .executableTarget(name: "WorkTimer", dependencies: ["WorkTimerCore"]),
        .testTarget(name: "WorkTimerCoreTests", dependencies: ["WorkTimerCore"]),
    ]
)
