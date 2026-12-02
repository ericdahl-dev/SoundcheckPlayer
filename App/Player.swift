import AVFAudio
import AudioIO
import CoreAudioIO
import Destinations
import Foundation
import Observation
import Playback
import Shows
import StemFolder

/// Plays one Take, or a folder of Stems from a DAW (#23), out of the interface, each Stem to the USB return of its
/// channel (#3), through ShowKit's EngineOutputDevice and a PlaybackSession. Never records. Jumps to the start or a Marker go to its exact sample (#4);
/// ShowKit's TakeTransport picks the Marker, as in ShowRecorder.
@MainActor
@Observable
final class Player {
    private(set) var takeFolder: URL?
    private(set) var isPlaying = false
    private(set) var seconds: Double = 0
    /// The Take's Markers, length and where to jump, for the Take loaded.
    private(set) var transport: TakeTransport?
    /// What the operator should know: the outputs found, channels that won't play, or what went wrong.
    private(set) var status: String?

    @ObservationIgnored private var session: PlaybackSession?
    @ObservationIgnored private var device: EngineOutputDevice?
    @ObservationIgnored private var access: DriveAccess?
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var sampleRate: Double = 48_000

    func play(_ take: TakeContents, access: DriveAccess?) {
        start(folder: take.folder, access: access, stems: take.stems.map { ($0.file, $0.usbChannels) },
              transport: TakeTransport.open(take))
    }

    /// Plays a folder of Stems on the channels `assignments` give (#23). No Markers: jumps go to the start only.
    func play(_ folder: StemFolderSummary, assignments: [ChannelAssignment], access: DriveAccess?) {
        let stems = StemFolderPlan.stems(files: folder.files, assignments: assignments)
        let unassigned = assignments.filter(\.channels.isEmpty).count
        start(folder: folder.folder, access: access, stems: stems, transport: nil,
              extraNote: unassigned == 0 ? nil : "\(unassigned) file\(unassigned == 1 ? " has" : "s have") no channel and won't play.")
    }

    private func start(folder: URL, access: DriveAccess?, stems files: [(file: URL, channels: [Int])], transport: TakeTransport?,
                       extraNote: String? = nil) {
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
            let device = try EngineOutputDevice(name: "Interface")
            // A Take at another rate than the interface is converted as it's read; the interface's rate is never
            // changed, since the mixer's clock belongs to the gig (Eric, 2026-12-02).
            let readers = try files.map { try AudioFileStemReader(url: $0.file, outputSampleRate: device.sampleRate) }
            let stems = zip(files, readers).map { PlaybackStem(usbChannels: $0.channels, reader: $1) }
            let session = PlaybackSession(stems: stems, outputChannelCount: device.outputChannelCount)
            try session.fill()
            session.startFeeder()
            try device.start(output: session.makeOutputHandler())
            session.play()
            self.session = session
            self.device = device
            sampleRate = device.sampleRate
            isPlaying = true
            self.transport = transport
            var note = "\(device.outputChannelCount) outputs at \(Int(device.sampleRate)) Hz."
            let otherRates = Set(readers.map(\.fileSampleRate).filter { $0 != device.sampleRate }).sorted()
            if !otherRates.isEmpty {
                note += " Converting from \(otherRates.map { "\(Int($0)) Hz" }.joined(separator: " and "))."
            }
            if let extraNote { note += " " + extraNote }
            if !session.unplayableUSBChannels.isEmpty {
                note += " No output for channel \(session.unplayableUSBChannels.map(String.init).joined(separator: ", "))."
            }
            status = note
            startTicker()
        } catch {
            status = "Couldn't play: \(error.localizedDescription)"
            stop()
        }
    }

    func togglePause() {
        guard let session else { return }
        if session.isPlaying { session.pause() } else { session.play() }
        isPlaying = session.isPlaying
    }

    /// Jumps to `frame` of the Take, playing or paused (#4).
    func jump(toFrame frame: Int) {
        guard let session, var transport else { return }
        transport.seek(toFrame: frame)
        do {
            try session.seek(toFrame: outputFrame(transport.position))
        } catch {
            status = "Couldn't jump: \(error.localizedDescription)"
            return
        }
        self.transport = transport
        seconds = transport.seconds
    }

    func jumpToStart() {
        guard transport == nil else { jump(toFrame: 0); return }
        // A folder of Stems has no Take transport: go to the start directly.
        guard let session else { return }
        do {
            try session.seek(toFrame: 0)
            seconds = 0
        } catch {
            status = "Couldn't jump: \(error.localizedDescription)"
        }
    }
    func nextMarker() { move { $0.nextMarker() } }
    func previousMarker() { move { $0.previousMarker() } }

    /// Moves from where playback is now, as the transport's Marker rules say.
    private func move(_ change: (inout TakeTransport) -> Void) {
        guard let session, var transport else { return }
        transport.seek(toFrame: takeFrame(session.playedFrames))
        change(&transport)
        jump(toFrame: transport.position)
    }

    /// A Take frame as a frame at the interface's rate, and back.
    private func outputFrame(_ takeFrame: Int) -> Int {
        guard let rate = transport?.sampleRate else { return takeFrame }
        return Int((Double(takeFrame) * sampleRate / Double(rate)).rounded())
    }

    private func takeFrame(_ outputFrame: Int) -> Int {
        guard let rate = transport?.sampleRate else { return outputFrame }
        return Int((Double(outputFrame) * Double(rate) / sampleRate).rounded())
    }

    func stop() {
        ticker?.cancel()
        ticker = nil
        device?.stopOutput()
        session?.stopFeeder()
        device = nil
        session = nil
        access?.end()
        access = nil
        isPlaying = false
        seconds = 0
        transport = nil
        takeFolder = nil
    }

    private func startTicker() {
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard let self, let session = self.session else { return }
                self.seconds = Double(session.playedFrames) / self.sampleRate
                if session.isFinished {
                    self.status = "Finished."
                    self.stop()
                    return
                }
            }
        }
    }
}
