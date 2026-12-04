// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ClipSight",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "ClipSightCore", targets: ["ClipSightCore"]),
        .executable(name: "ClipSight", targets: ["ClipSightApp"])
    ],
    targets: [
        .target(
            name: "ClipSightCore",
            path: "Sources/ClipSightCore"
        ),
        .executableTarget(
            name: "ClipSightApp",
            dependencies: ["ClipSightCore"],
            path: "Sources/ClipSightApp",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("Vision"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "ClipSightCoreTests",
            dependencies: ["ClipSightCore"],
            path: "Tests/ClipSightCoreTests"
        )
    ]
)
