// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "muteaudio",
    platforms: [.macOS(.v13)],
    targets: [
        .target(
            name: "MuteAudioCore",
            linkerSettings: [.linkedFramework("CoreAudio")]
        ),
        .testTarget(
            name: "MuteAudioCoreTests",
            dependencies: ["MuteAudioCore"]
        ),
    ]
)
