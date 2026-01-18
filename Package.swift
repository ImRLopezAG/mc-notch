// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "mc-notch",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .executable(name: "mc-notch", targets: ["mc-notch"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.5.0"),
        .package(url: "https://github.com/apple/swift-log", from: "1.5.0"),
    ],
    targets: [
        .target(
            name: "MCNotchCore",
            dependencies: [
                .product(name: "Logging", package: "swift-log"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency"),
            ]
        ),
        .executableTarget(
            name: "mc-notch",
            dependencies: [
                "MCNotchCore",
                .product(name: "Sparkle", package: "Sparkle"),
            ],
            path: "Sources/mc-notch",
            resources: [
                .process("Resources"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency"),
            ]
        ),

    ]
)
