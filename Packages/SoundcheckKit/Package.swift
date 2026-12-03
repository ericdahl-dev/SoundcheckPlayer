// swift-tools-version: 6.2
import PackageDescription

// SoundcheckPlayer's own code, apart from the app so it can be tested with `swift test`. Shared code is in ShowKit,
// pinned exactly as in ShowRecorder.
let apple: [Platform] = [.macOS, .iOS, .macCatalyst, .visionOS]

let package = Package(
    name: "SoundcheckKit",
    platforms: [.iOS("26.0"), .macOS("26.0")],
    products: [
        .library(name: "Playback", targets: ["Playback"]),
        .library(name: "StemFolder", targets: ["StemFolder"]),
        .library(name: "MixerSwitch", targets: ["MixerSwitch"]),
        .library(name: "ShowTakes", targets: ["ShowTakes"]),
        .library(name: "PlayerLayout", targets: ["PlayerLayout"]),
    ],
    dependencies: [
        // Shared with ShowRecorder, pinned exactly. 0.3.0 adds the X-Air USB return trims (#76); 0.3.1 builds on Linux.
        // This commit adds the X32's and M32's input blocks (#104); it is pinned by commit until its tag is pushed.
        .package(url: "https://github.com/ericdahl-dev/ShowKit", revision: "f045ffc1abb969f9aed93cc5f9564c2584d7c55a"),
    ],
    targets: [
        // Streaming a Take's Stems to the interface's outputs, each to the USB return of the channel it was recorded
        // from (#3). Disk reads run on a feeder thread; the audio thread only reads lock-free rings (ADR 0002).
        .target(name: "Playback", dependencies: [.product(name: "AudioIO", package: "ShowKit")]),
        // Folders of Stems from a DAW, not ShowRecorder (#23): which file goes to which channel. Pure, so it runs and
        // is tested anywhere, with no device or mixer.
        .target(name: "StemFolder"),
        .testTarget(name: "StemFolderTests", dependencies: ["StemFolder"]),
        // Switching the Mixer's inputs to USB and back, confirmed by reading the Mixer again (#8; UX review,
        // 2026-12-02: a Restore that never reached the Mixer used to look done).
        // MixerLink needs Apple's Network framework, so on Linux these build empty and their tests run in macOS CI.
        .target(name: "MixerSwitch", dependencies: [.product(name: "MixerLink", package: "ShowKit", condition: .when(platforms: apple))]),
        .testTarget(name: "MixerSwitchTests",
                    dependencies: ["MixerSwitch", .product(name: "MixerLink", package: "ShowKit", condition: .when(platforms: apple))]),
        // ShowRecorder's Takes as PlaybackItems (#5): which Copy plays, its Stems on their USB returns, and the Gaps that
        // play as silence, said in plain words.
        .target(name: "ShowTakes", dependencies: [
            "Playback", .product(name: "Shows", package: "ShowKit"), .product(name: "TakeFile", package: "ShowKit"),
            .product(name: "Destinations", package: "ShowKit"),
        ]),
        // Fixture Shows are written in temp folders by each test, with ShowKit's own Stem writer.
        .testTarget(name: "ShowTakesTests", dependencies: [
            "ShowTakes", "Playback", .product(name: "AudioIO", package: "ShowKit"), .product(name: "Shows", package: "ShowKit"),
            .product(name: "TakeFile", package: "ShowKit"), .product(name: "BroadcastWave", package: "ShowKit"),
            .product(name: "Destinations", package: "ShowKit"),
        ]),
        // How the player screen lays out Stem names on its meters (#53), on top of ShowKit's `MeterLaneLayout` and
        // `SourceNameLines`, and what its header, chips and transport show (#67). Pure, so each choice is tested without
        // a screen. Meters needs SwiftUI, so Apple platforms only.
        .target(name: "PlayerLayout", dependencies: ["Playback", .product(name: "Meters", package: "ShowKit", condition: .when(platforms: apple))]),
        .testTarget(name: "PlayerLayoutTests",
                    dependencies: ["PlayerLayout", .product(name: "Meters", package: "ShowKit", condition: .when(platforms: apple))]),
        // Fixtures are read from disk by path (#filePath), not bundled.
        // PlayerLayout too, so a scrub on the progress line is checked against the controller's samples (#75).
        // Meters too, so paused levels are run through ShowKit's own ballistics to rest (#81).
        .testTarget(name: "PlaybackTests", dependencies: [
            "Playback", "PlayerLayout", .product(name: "AudioIO", package: "ShowKit"),
            .product(name: "Meters", package: "ShowKit", condition: .when(platforms: apple)),
        ],
                    exclude: ["Fixtures"]),
    ]
)
