// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WaterBreak",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "WaterBreak", targets: ["WaterBreak"])
    ],
    targets: [
        .executableTarget(
            name: "WaterBreak",
            path: "Sources/WaterBreak"
        )
    ]
)
