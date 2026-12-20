import AVFAudio
import AudioIO
import CoreAudioIO
import Destinations
import Foundation
import Meters
import Observation
import Playback
import PlayerLayout
import Shows
import ShowTakes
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
    /// Starts asked for whose Take or folder hasn't loaded yet: the start flow says "playing" before `play` runs in
    /// its own Task, and a Show link must treat that gap as busy (Reality Checker, #207).
    private(set) var startsUnderWay = 0
    var isStarting: Bool { startsUnderWay > 0 }

    /// Loads what `load` plays, counted in `isStarting` from now until it returns.
    func start(_ load: @escaping @MainActor () async -> Void) {
        startsUnderWay += 1
        Task {
            await load()
            startsUnderWay -= 1
        }
    }
    /// The player screen's description of what's loaded, for the mini player's way back (#67). It changes only when
    /// what was asked for loads, and goes when playback stops (#122).
    private(set) var nowPlaying = MiniPlayer.NowPlaying<PlayerContent>()
    private(set) var snapshot = PlaybackSnapshot()
    /// The Take's Markers with their names; none for a folder of Stems.
    private(set) var markers: [NamedMarker] = []
    /// The last thing worth saying that isn't in the status line: played to the end, or what went wrong.
    private(set) var notice: String?
    /// The loaded item's meters (#25): which channels show, and which are dimmed, unplayable or linked.
    private(set) var lanes: [MeterLane] = []
    /// The meters' levels, kept apart from the rest so a new reading redraws the meters and nothing else.
    let meterModel = MeterModel()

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
    @ObservationIgnored private var meterStems: [MeterLanes.Stem] = []
    @ObservationIgnored private var lastMeterRead = ContinuousClock.now

    init() {
        #if os(macOS)
        // The controller opens the device in load(), which Player calls on the main actor.
        var device: () throws -> any AudioOutputDevice = { [outputs] in
            try MainActor.assumeIsolated {
                try EngineOutputDevice(name: outputs.chosen?.name ?? "Interface", deviceID: outputs.chosenDeviceID)
            }
        }
        #else
        var device: () throws -> any AudioOutputDevice = { try EngineOutputDevice(name: "Interface") }
        #endif
        #if DEBUG
        if let preview = DebugPreview.device { device = { preview } }
        #endif
        controller = PlaybackController(device: device)
        let events = controller.events
        listener = Task { [weak self] in
            for await event in events { self?.handle(event) }
        }
        // The output went away or changed (#6): the controller pauses where it was, and Play goes on from there.
        watch(.AVAudioEngineConfigurationChange) { _ in "The output changed." }
        #if os(iOS)
        watch(AVAudioSession.routeChangeNotification, Self.routeLoss)
        watch(AVAudioSession.interruptionNotification, Self.interruption)
        #endif
    }

    /// A ShowRecorder Take on its channels (#5), saying so when its Gaps play as silence.
    func play(_ take: ShowTake, access: DriveAccess?) {
        start(PlaybackItem(take: take), folder: take.contents.folder, access: access,
              markers: take.contents.markers.map { NamedMarker(position: $0.position, name: $0.name) })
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
                return .init(name: StemDisplayName.name(file.lastPathComponent), usbChannels: stem.channels) { rate in try AudioFileStemReader(url: file, outputSampleRate: rate) }
            },
            sampleRate: rate, lengthFrames: length, sourceRates: formats.map(\.rate),
            unassignedFiles: assignments.filter(\.channels.isEmpty).count)
        start(item, folder: folder.folder, access: access, markers: [])
    }

    /// The outputs Play is about to use, read before the start flow plans a switch (#164), so a device's own speaker
    /// (2 outputs or fewer) is never offered one. On a Mac, the chosen device; on an iPhone or iPad, the current route,
    /// with the session set up as `start` does. Nil when not known, which plans the switch as before.
    func outputsBeforePlay() -> Int? {
        #if DEBUG
        if let preview = DebugPreview.device { return preview.outputChannelCount }
        #endif
        #if os(macOS)
        return outputs.chosen?.outputs
        #else
        let audio = AVAudioSession.sharedInstance()
        guard (try? audio.setCategory(.playback, mode: .default)) != nil, (try? audio.setActive(true)) != nil else { return nil }
        let count = audio.maximumOutputNumberOfChannels
        return count > 0 ? count : nil
        #endif
    }

    /// Play was pressed on `content`'s player screen. The mini player follows once it loads: until then, and after a
    /// Cancel at the switch question, it stays on what still plays (#122).
    func asked(for content: PlayerContent) {
        nowPlaying.ask(content, folder: content.folder)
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
            nowPlaying.loaded(folder)
            meterStems = item.meterStems
            self.markers = markers.sorted { $0.position < $1.position }
            controller.play()
            refresh()
            startTicker()
        } catch {
            stop()
            notice = "Couldn't start playing. Check that the audio interface is connected, then press Play again."
        }
    }

    func togglePause() {
        #if os(iOS)
        // An interruption deactivates the session; Play after one activates it again.
        if !isPlaying { try? AVAudioSession.sharedInstance().setActive(true) }
        #endif
        controller.togglePlay()
        refresh()
    }
    func jump(toFrame frame: Int) { controller.jump(toFrame: frame); refresh() }
    func jumpToStart() { controller.jumpToStart(); refresh() }
    func nextMarker() { controller.nextMarker(); refresh() }
    func previousMarker() { controller.previousMarker(); refresh() }
    /// Back (negative) or forward by `seconds`, on a Folder of Stems or a Take with no Markers (#68).
    func skip(seconds: Double) { controller.skip(seconds: seconds); refresh() }
    /// The stereo prep preview on a phone or headphones (#39), offered when the snapshot says so.
    func setPreview(_ on: Bool) { controller.setPreview(on); refresh() }

    func stop() {
        ticker?.cancel()
        ticker = nil
        controller.stop()
        access?.end()
        access = nil
        takeFolder = nil
        nowPlaying.stopped()
        markers = []
        meterStems = []
        notice = nil
        refresh()
    }

    private func handle(_ event: PlaybackEvent) {
        switch event {
        case .finished: notice = "Played to the end."
        case .failed(let why): notice = why
        case .stopped: break
        case .interfaceLost(let why):
            refresh()
            let whole = Int(snapshot.seconds)
            notice = "\(why) Paused at \(whole / 60):\(String(format: "%02d", whole % 60))."
        }
        refresh()
    }

    private func watch(_ name: Notification.Name, _ why: @escaping @Sendable ([AnyHashable: Any]?) -> String?) {
        let controller = controller
        Task {
            for await reason in NotificationCenter.default.notifications(named: name).compactMap({ why($0.userInfo) }) {
                controller.interfaceLost(reason)
            }
        }
    }

    #if os(iOS)
    nonisolated private static func routeLoss(_ info: [AnyHashable: Any]?) -> String? {
        guard let raw = info?[AVAudioSessionRouteChangeReasonKey] as? UInt else { return nil }
        switch AVAudioSession.RouteChangeReason(rawValue: raw) {
        case .oldDeviceUnavailable: return "The interface was unplugged."
        case .newDeviceAvailable: return "Another output was plugged in."
        default: return nil
        }
    }

    nonisolated private static func interruption(_ info: [AnyHashable: Any]?) -> String? {
        guard let raw = info?[AVAudioSessionInterruptionTypeKey] as? UInt,
              AVAudioSession.InterruptionType(rawValue: raw) == .began else { return nil }
        return "Playback was interrupted."
    }
    #endif

    /// Reads the controller: where playback stands, and each output's level since the last read for the meters (#25).
    private func refresh() {
        var now = controller.snapshot()
        let levels = now.levels
        let stemLevels = now.stemLevels
        now.levels = []
        now.stemLevels = []
        // Only a change redraws what reads the snapshot; the levels go to the meters alone.
        if now != snapshot { snapshot = now }
        let fresh = MeterLanes.lanes(stems: meterStems, outputs: now.output?.channelCount, previewMix: now.previewMixing)
        if fresh != lanes {
            lanes = fresh
            meterModel.reset(channelCount: fresh.count)
        }
        let clock = ContinuousClock.now
        let elapsed = (clock - lastMeterRead).components
        lastMeterRead = clock
        let seconds = min(max(Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18, 0.001), 0.25)
        // Lane n shows output n, or in the preview mix its own Stem's level before the mix (#65); paused, nothing
        // plays, so the meters fall.
        let source = now.previewMixing ? stemLevels : levels
        meterModel.update(from: fresh.map { lane in
            let level = source.indices.contains(lane.channel - 1) ? source[lane.channel - 1] : OutputLevel(peak: 0, meanRectified: 0, frames: 0)
            return ChannelLevel(peak: level.peak, meanRectified: level.meanRectified, frames: level.frames)
        }, seconds: seconds)
    }

    /// Polls the controller 30 times a second while something is loaded, as ShowRecorder's record screen does for its
    /// meters.
    private func startTicker() {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(33))
                guard let self else { return }
                self.refresh()
                if self.snapshot.state == .playing { self.notice = nil }
            }
        }
    }
}
