// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "simple-md",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "simple-md", targets: ["simple-md"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "simple-md",
            dependencies: []
        ),
        .testTarget(
            name: "simple-mdTests",
            dependencies: ["simple-md"]
        )
    ]
)
