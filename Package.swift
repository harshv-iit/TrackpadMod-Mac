// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "TrackpadMod",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "TrackpadMod", targets: ["TrackpadMod"])
    ],
    targets: [
        .executableTarget(
            name: "TrackpadMod",
            path: "Sources/TrackpadMod",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("AudioToolbox"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("Carbon")
            ]
        )
    ]
)
