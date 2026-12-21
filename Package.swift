// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "muteaudio",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "muteaudio", targets: ["muteaudio"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.8.2"),
    ],
    targets: [
        .target(
            name: "MuteAudioCore",
            linkerSettings: [.linkedFramework("CoreAudio")]
        ),
        .executableTarget(
            name: "muteaudio",
            dependencies: [
                "MuteAudioCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .testTarget(
            name: "MuteAudioCoreTests",
            dependencies: ["MuteAudioCore"]
        ),
    ]
)
