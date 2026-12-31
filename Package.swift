// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CountdownAssistant",
    defaultLocalization: "zh-Hans",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "CountdownAssistant", targets: ["CountdownAssistant"]),
        .library(name: "CountdownCore", targets: ["CountdownCore"])
    ],
    targets: [
        .target(
            name: "CountdownCore",
            path: "Sources/CountdownCore"
        ),
        .executableTarget(
            name: "CountdownAssistant",
            dependencies: ["CountdownCore"],
            path: "Sources/CountdownAssistant"
        ),
        .testTarget(
            name: "CountdownCoreTests",
            dependencies: ["CountdownCore"],
            path: "Tests/CountdownCoreTests"
        )
    ]
)
