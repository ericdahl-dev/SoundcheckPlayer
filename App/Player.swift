import AVFAudio
import AudioIO
import CoreAudioIO
import Destinations
import Foundation
import Observation
import Playback
import Shows
import StemFolder

/// The screen's view of playback (#31): a thin @Observable shell over SoundcheckKit's PlaybackController, which owns
/// the state machine, Marker jumps in Take frames, and finish and read errors, and is tested with a fake device. This
/// shell only describes a Take or a folder of Stems as a PlaybackItem, sets up the iOS audio session, holds the
/// folder open while it plays, and follows the controller the way ShowRecorder's screen follows its recorder: it polls
/// a snapshot ten times a second and listens to one stream of events.
@MainActor
@Observable
final class Player {
    /// One of the Take's Markers, for the list under the play bar.
    struct NamedMarker: Equatable {
        var position: Int
        var name: String
    }

    /// The Take or folder loaded, which tells the rows which one is playing.
    private(set) var takeFolder: URL?
    private(set) var snapshot = PlaybackSnapshot()
    /// The Take's Markers with their names; none for a folder of Stems.
    private(set) var markers: [NamedMarker] = []
    /// The last thing worth saying that isn't in the status line: played to the end, or what went wrong.
    private(set) var notice: String?

    var isPlaying: Bool { snapshot.state == .playing }
    var seconds: Double { snapshot.seconds }
    var lengthSeconds: Double { snapshot.lengthSeconds }
    var sampleRate: Double { snapshot.sampleRate }
    /// What the operator should know: a notice, else the controller's status line (outputs, conversion, channels).
    var status: String? { notice ?? snapshot.status }

    #if os(macOS)
    /// The Mac's output devices and the chosen one (#10); an iPhone or iPad plays to its current route.
    let outputs = MacOutputs()
    #endif
    @ObservationIgnored private let controller: PlaybackController
    @ObservationIgnored private var access: DriveAccess?
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var listener: Task<Void, Never>?

    init() {
        #if os(macOS)
        // The controller opens the device in load(), which Player calls on the main actor.
        controller = PlaybackController(device: { [outputs] in
            try MainActor.assumeIsolated {
                try EngineOutputDevice(name: outputs.chosen?.name ?? "Interface", deviceID: outputs.chosenDeviceID)
            }
        })
        #else
        controller = PlaybackController(device: { try EngineOutputDevice(name: "Interface") })
        #endif
        let events = controller.events
        listener = Task { [weak self] in
            for await event in events { self?.handle(event) }
        }
    }

    func play(_ take: TakeContents, access: DriveAccess?) {
        let item = PlaybackItem(
            stems: take.stems.map { stem in
                let file = stem.file
                return .init(usbChannels: stem.usbChannels) { rate in try AudioFileStemReader(url: file, outputSampleRate: rate) }
            },
            sampleRate: Double(take.sampleRate), lengthFrames: TakeTransport.open(take).lengthFrames,
            markers: take.markers.map(\.position), sourceRates: [Double(take.sampleRate)])
        start(item, folder: take.folder, access: access,
              markers: take.markers.map { NamedMarker(position: $0.position, name: $0.name) })
    }

    /// A folder of Stems on the channels `assignments` give (#23). Its files may differ in rate: Take frames are
    /// counted at the highest, and each file is converted to the interface's rate as it's read.
    func play(_ folder: StemFolderSummary, assignments: [ChannelAssignment], access: DriveAccess?) {
        let stems = StemMapping(folder: folder.folder, assignments: assignments).stems
        let formats = stems.compactMap { try? AVAudioFile(forReading: $0.file) }
            .map { (rate: $0.fileFormat.sampleRate, length: $0.length) }
        let rate = formats.map(\.rate).max() ?? 48_000
        let length = formats.map { Int((Double($0.length) * rate / $0.rate).rounded()) }.max() ?? 0
        let item = PlaybackItem(
            stems: stems.map { stem in
                let file = stem.file
                return .init(usbChannels: stem.channels) { rate in try AudioFileStemReader(url: file, outputSampleRate: rate) }
            },
            sampleRate: rate, lengthFrames: length, sourceRates: formats.map(\.rate),
            unassignedFiles: assignments.filter(\.channels.isEmpty).count)
        start(item, folder: folder.folder, access: access, markers: [])
    }

    private func start(_ item: PlaybackItem, folder: URL, access: DriveAccess?, markers: [NamedMarker]) {
        stop()
        self.access = access
        takeFolder = folder
        do {
            #if os(iOS)
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.playback, mode: .default)
            try audio.setActive(true)
            try? audio.setPreferredOutputNumberOfChannels(audio.maximumOutputNumberOfChannels)
            #endif
            try controller.load(item)
            self.markers = markers.sorted { $0.position < $1.position }
            controller.play()
            refresh()
            startTicker()
        } catch {
            stop()
            notice = "Couldn't start playing. Check that the audio interface is connected, then press Play again."
        }
    }

    func togglePause() { controller.togglePlay(); refresh() }
    func jump(toFrame frame: Int) { controller.jump(toFrame: frame); refresh() }
    func jumpToStart() { controller.jumpToStart(); refresh() }
    func nextMarker() { controller.nextMarker(); refresh() }
    func previousMarker() { controller.previousMarker(); refresh() }

    func stop() {
        ticker?.cancel()
        ticker = nil
        controller.stop()
        access?.end()
        access = nil
        takeFolder = nil
        markers = []
        notice = nil
        refresh()
    }

    private func handle(_ event: PlaybackEvent) {
        switch event {
        case .finished: notice = "Played to the end."
        case .failed(let why): notice = why
        case .stopped: break
        }
        refresh()
    }

    private func refresh() { snapshot = controller.snapshot() }

    /// Polls the controller ten times a second while something is loaded, as ShowRecorder's Take player does.
    private func startTicker() {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard let self else { return }
                self.refresh()
                if self.snapshot.state == .playing { self.notice = nil }
            }
        }
    }
}
