import AVFAudio
import AudioIO
import CoreAudioIO
import Destinations
import Foundation
import Observation
import Playback
import Shows

/// Plays one Take out of the interface, each Stem to the USB return of its channel (#3), through ShowKit's
/// EngineOutputDevice and a PlaybackSession. Never records. Jumps to the start or a Marker go to its exact sample (#4);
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
        stop()
        self.access = access
        takeFolder = take.folder
        do {
            #if os(iOS)
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.playback, mode: .default)
            // Ask for the Take's rate before the output starts: the iPhone's own speaker runs at 44.1 kHz until asked,
            // and a 48 kHz Take then couldn't play (Eric's iPhone, 2026-12-02). An interface that can't change keeps
            // its rate, and the check below says so.
            try? audio.setPreferredSampleRate(Double(take.sampleRate))
            try audio.setActive(true)
            try? audio.setPreferredOutputNumberOfChannels(audio.maximumOutputNumberOfChannels)
            #endif
            let device = try EngineOutputDevice(name: "Interface")
            guard Double(take.sampleRate) == device.sampleRate else {
                status = "This Take is at \(take.sampleRate) Hz and the output at \(Int(device.sampleRate)) Hz, which can't change to match."
                return
            }
            let stems = try take.stems.map { PlaybackStem(usbChannels: $0.usbChannels, reader: try AudioFileStemReader(url: $0.file)) }
            let session = PlaybackSession(stems: stems, outputChannelCount: device.outputChannelCount)
            try session.fill()
            session.startFeeder()
            try device.start(output: session.makeOutputHandler())
            session.play()
            self.session = session
            self.device = device
            sampleRate = device.sampleRate
            isPlaying = true
            transport = TakeTransport.open(take)
            var note = "\(device.outputChannelCount) outputs at \(Int(device.sampleRate)) Hz."
            if !session.unplayableUSBChannels.isEmpty {
                note += " No output for USB \(session.unplayableUSBChannels.map(String.init).joined(separator: ", "))."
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
            try session.seek(toFrame: transport.position)
        } catch {
            status = "Couldn't jump: \(error.localizedDescription)"
            return
        }
        self.transport = transport
        seconds = Double(transport.position) / sampleRate
    }

    func jumpToStart() { jump(toFrame: 0) }
    func nextMarker() { move { $0.nextMarker() } }
    func previousMarker() { move { $0.previousMarker() } }

    /// Moves from where playback is now, as the transport's Marker rules say.
    private func move(_ change: (inout TakeTransport) -> Void) {
        guard let session, var transport else { return }
        transport.seek(toFrame: session.playedFrames)
        change(&transport)
        jump(toFrame: transport.position)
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
