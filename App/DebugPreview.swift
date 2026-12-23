#if DEBUG
import Appearance
import AudioIO
import Foundation
import Playback
import Shows
import ShowTakes
import StemFolder
import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Debug-only launch arguments for checking the player screen by eye (#25). Never in a Release build.
/// - `-previewTake <folder>`: opens the first Take of the first Show in `<folder>` (a full path, or one inside the app's
///   Documents) on the player screen.
/// - `-previewFolder <folder>`: opens that Folder of Stems instead, on the channels the rules give it (#67).
/// - `-previewTakeNumber <n>`: that Take of the Show, not the first.
/// - `-previewScreen takes`: the Show's Take list instead, with the Take playing in the mini player (#67).
/// - `-previewOutputs <n>`: plays to a silent fake interface with `n` outputs, pulled by a timer, instead of the real
///   output, so every meter moves without a sound.
/// - `-previewInterfaceName <name>`: names that fake interface, for screenshots ("X18/XR18"); otherwise it is
///   "Preview interface (silent)".
/// - `-previewAutoplay YES`: presses Play; `-previewPauseAfter <seconds>` pauses again after that long.
/// - `-previewStartFlow YES`: Play on a Take goes through the start flow, as in the app: with a Mixer set up
///   (`-mixerAddress`), it reads the Mixer and asks to switch its channels to USB first.
/// - `-previewMixerLabel <text>`: the Mixer chip shows this instead of the address, for a mixer simulator on 127.0.0.1.
/// - `-previewLandscape YES`: turns an iPhone or iPad to landscape, for a Simulator with no window to turn.
enum DebugPreview {
    static let device: FakeAudioDevice? = {
        let outputs = UserDefaults.standard.integer(forKey: "previewOutputs")
        guard outputs > 0 else { return nil }
        let name = PreviewInterface.name(asked: UserDefaults.standard.string(forKey: "previewInterfaceName"))
        let device = FakeAudioDevice(name: name, inputChannelCount: 0, outputChannelCount: outputs)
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

    static var stemFolder: URL? {
        UserDefaults.standard.string(forKey: "previewFolder").map { URL(filePath: $0, directoryHint: .isDirectory) }
    }

    static var autoplay: Bool { UserDefaults.standard.bool(forKey: "previewAutoplay") }

    static var startFlow: Bool { UserDefaults.standard.bool(forKey: "previewStartFlow") }

    /// `-previewPauseAfter <seconds>`: pauses that long after autoplay, for a paused screen with moving meters behind it.
    @MainActor
    static func pauseIfAsked(_ player: Player) async {
        let seconds = UserDefaults.standard.double(forKey: "previewPauseAfter")
        guard seconds > 0 else { return }
        try? await Task.sleep(for: .seconds(seconds))
        if player.isPlaying { player.togglePause() }
    }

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

/// The player screen alone, on the `-previewTake` Take or `-previewFolder` folder, playing without the start flow.
struct DebugPreviewScreen: View {
    @State private var player = Player()
    @State private var routing = MixerRouting()
    @State private var take: ShowTake?
    @State private var takes: [ShowTake] = []
    @State private var folder: (summary: StemFolderSummary, assignments: [ChannelAssignment])?

    /// Plays the Take: straight away, or through the start flow with `-previewStartFlow`, as ContentView does.
    private func start(_ take: ShowTake) {
        guard DebugPreview.startFlow else { player.play(take, access: nil); return }
        Task {
            await routing.flow.play(take.contents.folder, stems: take.contents.stems.map(\.usbChannels),
                                    outputs: player.outputsBeforePlay()) {
                player.play(take, access: nil)
            }
        }
    }

    var body: some View {
        NavigationStack {
            if UserDefaults.standard.string(forKey: "previewScreen") == "takes", let take {
                TakeList(show: take.contents.metadata.show, takes: takes, player: player, routing: routing) { player.play($0, access: nil) }
                    .task {
                        player.asked(for: PlayerContent(take: take, show: take.contents.metadata.show))
                        if DebugPreview.autoplay { player.play(take, access: nil) }
                        await DebugPreview.pauseIfAsked(player)
                    }
            } else if let folder {
                let content = PlayerContent(
                    title: folder.summary.name, subtitle: "\(folder.summary.files.count) Stems", folder: folder.summary.folder,
                    stems: folder.assignments.filter { !$0.channels.isEmpty }.map {
                        .init(name: StemDisplayName.name($0.file), usbChannels: $0.channels)
                    }, isFolder: true)
                PlayerScreen(content: content, player: player, routing: routing) {
                    player.play(folder.summary, assignments: folder.assignments, access: nil)
                }
                .task {
                    if DebugPreview.autoplay { player.play(folder.summary, assignments: folder.assignments, access: nil) }
                    await DebugPreview.pauseIfAsked(player)
                }
            } else if let take {
                PlayerScreen(content: PlayerContent(take: take, show: take.contents.metadata.show), player: player, routing: routing) {
                    start(take)
                }
                .task {
                    if DebugPreview.autoplay {
                        player.asked(for: PlayerContent(take: take, show: take.contents.metadata.show))
                        start(take)
                    }
                    await DebugPreview.pauseIfAsked(player)
                }
            } else {
                Text("No Take in \(DebugPreview.takeFolder?.path ?? "the preview folder").")
            }
        }
        .modifier(StartDialog(flow: routing.flow))
        .appearanceRoot()
        .task {
            DebugPreview.turnIfAsked()
            if let url = DebugPreview.stemFolder {
                let summary = StemFolderSummary(name: url.lastPathComponent, folder: url, files: StemFolderScan.audioFiles(in: url))
                let assignments = ChannelMapping(probe: AudioFileProbe(), store: SavedMappingStore(defaults: .standard))
                    .load(url, files: summary.files).assignments
                folder = (summary, assignments)
                return
            }
            guard let picked = DebugPreview.takeFolder else { return }
            let folder = ShowRecorderFolder(picked: picked)
            let takes = folder.shows().first.map { folder.takes(ofShow: $0.name) } ?? []
            self.takes = takes
            let number = UserDefaults.standard.integer(forKey: "previewTakeNumber")
            take = takes.first { $0.contents.metadata.take == number } ?? takes.first
        }
    }
}
#endif
