#if DEBUG
import AudioIO
import Foundation
import Shows
import ShowTakes
import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Debug-only launch arguments for checking the player screen by eye (#25). Never in a Release build.
/// - `-previewTake <folder>`: opens the first Take of the first Show in `<folder>` (a full path, or one inside the app's
///   Documents) on the player screen.
/// - `-previewOutputs <n>`: plays to a silent fake interface with `n` outputs, pulled by a timer, instead of the real
///   output, so every meter moves without a sound.
/// - `-previewAutoplay YES`: presses Play.
/// - `-previewLandscape YES`: turns an iPhone or iPad to landscape, for a Simulator with no window to turn.
enum DebugPreview {
    static let device: FakeAudioDevice? = {
        let outputs = UserDefaults.standard.integer(forKey: "previewOutputs")
        guard outputs > 0 else { return nil }
        let device = FakeAudioDevice(name: "Preview interface (silent)", inputChannelCount: 0, outputChannelCount: outputs)
        let thread = Thread {
            while true {
                _ = device.pull(frameCount: 1_600)
                Thread.sleep(forTimeInterval: 1_600 / 48_000)
            }
        }
        thread.name = "Debug preview output"
        thread.start()
        return device
    }()

    static var takeFolder: URL? {
        guard let name = UserDefaults.standard.string(forKey: "previewTake") else { return nil }
        return name.hasPrefix("/") ? URL(filePath: name, directoryHint: .isDirectory)
            : URL.documentsDirectory.appending(path: name, directoryHint: .isDirectory)
    }

    static var autoplay: Bool { UserDefaults.standard.bool(forKey: "previewAutoplay") }

    @MainActor
    static func turnIfAsked() {
        #if os(iOS)
        guard UserDefaults.standard.bool(forKey: "previewLandscape") else { return }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight))
        }
        #endif
    }
}

/// The player screen alone, on the `-previewTake` Take, playing without the start flow.
struct DebugPreviewScreen: View {
    @State private var player = Player()
    @State private var routing = MixerRouting()
    @State private var take: ShowTake?

    var body: some View {
        NavigationStack {
            if let take {
                PlayerScreen(content: PlayerContent(take: take, show: take.contents.metadata.show), player: player, routing: routing) {
                    player.play(take, access: nil)
                }
                .task { if DebugPreview.autoplay { player.play(take, access: nil) } }
            } else {
                Text("No Take in \(DebugPreview.takeFolder?.path ?? "the preview folder").")
            }
        }
        .task {
            DebugPreview.turnIfAsked()
            guard let picked = DebugPreview.takeFolder else { return }
            let folder = ShowRecorderFolder(picked: picked)
            take = folder.shows().first.flatMap { folder.takes(ofShow: $0.name).first }
        }
    }
}
#endif
