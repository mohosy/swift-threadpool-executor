// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "swift-threadpool-executor",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "ThreadPoolCore",
            targets: ["ThreadPoolCore"]
        ),
        .executable(
            name: "threadpool",
            targets: ["ThreadPoolCLI"]
        )
    ],
    targets: [
        .target(
            name: "ThreadPoolCore"
        ),
        .executableTarget(
            name: "ThreadPoolCLI",
            dependencies: ["ThreadPoolCore"]
        ),
        .testTarget(
            name: "ThreadPoolCoreTests",
            dependencies: ["ThreadPoolCore"]
        )
    ]
)
