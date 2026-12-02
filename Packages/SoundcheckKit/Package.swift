// swift-tools-version: 6.2
import PackageDescription

// SoundcheckPlayer's own code, apart from the app so it can be tested with `swift test`. Shared code is in ShowKit,
// pinned exactly as in ShowRecorder.
let package = Package(
    name: "SoundcheckKit",
    platforms: [.iOS("26.0"), .macOS("26.0")],
    products: [
        .library(name: "Playback", targets: ["Playback"]),
    ],
    dependencies: [
        .package(url: "https://github.com/ericdahl-dev/ShowKit", exact: "0.1.0"),
    ],
    targets: [
        // Streaming a Take's Stems to the interface's outputs, each to the USB return of the channel it was recorded
        // from (#3). Disk reads run on a feeder thread; the audio thread only reads lock-free rings (ADR 0002).
        .target(name: "Playback", dependencies: [.product(name: "AudioIO", package: "ShowKit")]),
        .testTarget(name: "PlaybackTests", dependencies: ["Playback", .product(name: "AudioIO", package: "ShowKit")]),
    ]
)
