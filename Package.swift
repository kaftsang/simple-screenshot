// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Screenshot",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Screenshot", targets: ["ScreenshotApp"])
    ],
    targets: [
        .executableTarget(
            name: "ScreenshotApp",
            resources: [
                .process("Resources")
            ],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("Carbon"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("Vision")
            ]
        )
    ]
)
