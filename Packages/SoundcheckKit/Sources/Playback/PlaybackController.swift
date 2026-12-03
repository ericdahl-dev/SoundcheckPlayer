import AudioIO
import Foundation

/// Something to play (#31): a ShowRecorder Take or a folder of Stems, described the same way. Positions are in Take
/// frames, counted at `sampleRate`.
public struct PlaybackItem: Sendable {
    public struct Stem: Sendable {
        /// What the Stem is called: the Source's name for a Take, the file's for a folder of Stems.
        public var name: String
        /// The channels (from 1) it plays on: one for mono, two for a stereo pair.
        public var usbChannels: [Int]
        /// Opens the Stem's reader at the interface's sample rate.
        public var open: @Sendable (_ outputSampleRate: Double) throws -> any StemReading

        public init(name: String = "", usbChannels: [Int], open: @escaping @Sendable (_ outputSampleRate: Double) throws -> any StemReading) {
            self.name = name
            self.usbChannels = usbChannels
            self.open = open
        }
    }

    public var stems: [Stem]
    /// The rate Take frames are counted at: the Take's own.
    public var sampleRate: Double
    public var lengthFrames: Int
    /// The operator's Markers, in Take frames; none for a folder of Stems.
    public var markers: [Int]
    /// The rates of the files, for the status line.
    public var sourceRates: [Double]
    /// Files of a folder of Stems with no channel.
    public var unassignedFiles: Int
    /// Said at the end of the status line, such as a Take's Gaps that play as silence (#5).
    public var note: String?

    /// The Stems as the meters see them (#25).
    public var meterStems: [MeterLanes.Stem] { stems.map { MeterLanes.Stem(name: $0.name, usbChannels: $0.usbChannels) } }

    public init(stems: [Stem], sampleRate: Double, lengthFrames: Int, markers: [Int] = [], sourceRates: [Double] = [],
                unassignedFiles: Int = 0, note: String? = nil) {
        self.stems = stems
        self.sampleRate = sampleRate
        self.lengthFrames = lengthFrames
        self.markers = markers
        self.sourceRates = sourceRates
        self.unassignedFiles = unassignedFiles
        self.note = note
    }
}

/// What the screen polls (#31), like ShowRecorder's meter loop: where playback stands.
public struct PlaybackSnapshot: Equatable, Sendable {
    /// The interface playing: its name, rate and output count.
    public struct Output: Equatable, Sendable {
        public var name: String
        public var sampleRate: Double
        public var channelCount: Int

        public init(name: String, sampleRate: Double, channelCount: Int) {
            self.name = name
            self.sampleRate = sampleRate
            self.channelCount = channelCount
        }
    }

    public enum State: Equatable, Sendable { case stopped, paused, playing, finished, failed(String) }
    public var state: State = .stopped
    /// Take frames played.
    public var position = 0
    public var seconds: Double = 0
    public var lengthSeconds: Double = 0
    public var markers: [Int] = []
    public var sampleRate: Double = 48_000
    public var status: String?
    /// Each output's level since the last snapshot, one per output, for the meters (#25); empty when nothing is loaded.
    public var levels: [OutputLevel] = []
    /// In the preview mix (#65): each USB Channel's own level before the mix, since the last snapshot, one per channel
    /// up to the last with a Stem, so every Stem's lane moves. Empty with the preview off.
    public var stemLevels: [OutputLevel] = []
    /// The interface, while one is open; nil when stopped.
    public var output: Output?
    /// The stereo prep preview can be turned on (#39): 2 outputs or fewer, and Stems on channels past them.
    public var previewOffered = false
    /// Every Stem is mixed to the outputs, not played on its own channel (#39).
    public var previewMixing = false

    public init() {}
}

/// The moments, as a stream with one listener (#31), like ShowRecorder's TakeSequencer events.
public enum PlaybackEvent: Equatable, Sendable {
    case finished
    case failed(String)
    case stopped
    /// The interface went away or the output changed (#6): paused where it was, and why.
    case interfaceLost(String)
}

/// Plays a `PlaybackItem` out of an `AudioOutputDevice` (#31): the state machine, Marker jumps in Take frames, and
/// finish and read errors reported. Tested with FakeAudioDevice; the app wraps it in an @Observable shell.
public final class PlaybackController: @unchecked Sendable {
    public enum Feeding: Sendable {
        /// A feeder thread keeps the read-ahead topped up.
        case thread
        /// The caller calls `feed()`: for tests.
        case manual
    }

    /// Jumping to the previous Marker within this long after one goes to the one before it, as on a CD player.
    public static let previousMarkerGrace: Double = 2

    public let events: AsyncStream<PlaybackEvent>
    private let emit: AsyncStream<PlaybackEvent>.Continuation
    private let makeDevice: () throws -> any AudioOutputDevice
    private let feeding: Feeding

    /// Guards everything below: the app calls in on the main actor, the feeder thread reports read errors. Recursive,
    /// as a read error found while loading is reported from inside `load`. Never taken on the audio thread.
    private let lock = NSRecursiveLock()
    private var device: (any AudioOutputDevice)?
    private var session: PlaybackSession?
    private var item: PlaybackItem?
    /// Output frames per Take frame: 2 for a 48 kHz Take on a 96 kHz interface.
    private var ratio: Double = 1
    private var state: PlaybackSnapshot.State = .stopped
    private var status: String?
    /// Where playback was when the interface went away (#6): the device is stopped, and Play opens it again here.
    private var lostAt: Int?

    public init(device: @escaping () throws -> any AudioOutputDevice, feeding: Feeding = .thread) {
        makeDevice = device
        self.feeding = feeding
        (events, emit) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(32))
    }

    deinit {
        unload()
        emit.finish()
    }

    /// The stereo prep preview is offered (#39) when the interface has 2 outputs or fewer and the item uses a channel
    /// past them. With the mixer connected it never is: each Stem plays on its own channel.
    public static func offersPreview(outputs: Int, usedChannels: [Int]) -> Bool {
        outputs <= 2 && usedChannels.contains { $0 > outputs }
    }

    /// Whether the preview plays when it's offered (#39): on unless turned off.
    public private(set) var previewWanted = true

    /// Turns the preview on or off (#39). Takes effect at once, at the same position, playing or paused.
    public func setPreview(_ on: Bool) {
        lock.lock()
        defer { lock.unlock() }
        guard on != previewWanted else { return }
        previewWanted = on
        guard let item, session != nil, lostAt == nil, !isFailed else { return }
        let at = position()
        let was = state
        do {
            try load(item)
        } catch {
            emit.yield(.interfaceLost("Couldn't play: \(Self.describe(error))"))
            return
        }
        seek(toTakeFrame: at)
        if was == .playing { play() }
    }

    // MARK: - Loading

    /// Stops what was loaded, opens the device and the Stems, and starts output, paused at the start. Throws when the
    /// device or a Stem can't be opened; a read that fails later is reported as `.failed`.
    public func load(_ item: PlaybackItem) throws {
        lock.lock()
        defer { lock.unlock() }
        unload()
        let device = try makeDevice()
        let stems = try item.stems.map { PlaybackStem(usbChannels: $0.usbChannels, reader: try $0.open(device.sampleRate)) }
        let offered = Self.offersPreview(outputs: device.outputChannelCount, usedChannels: item.stems.flatMap(\.usbChannels))
        let session = PlaybackSession(stems: stems, outputChannelCount: device.outputChannelCount,
                                      previewMix: offered && previewWanted)
        try device.start(output: session.makeOutputHandler())
        self.device = device
        self.session = session
        self.item = item
        ratio = device.sampleRate / max(item.sampleRate, 1)
        state = .paused
        status = PlaybackStatus.text(outputs: device.outputChannelCount, outputRate: device.sampleRate,
                                     sourceRates: item.sourceRates, usedChannels: item.stems.flatMap(\.usbChannels),
                                     unplayableChannels: session.unplayableUSBChannels, unassignedFiles: item.unassignedFiles,
                                     previewMix: session.isPreviewMix)
            + (item.note.map { " " + $0 } ?? "")
        fill()
        if feeding == .thread, !isFailed {
            session.startFeeder { [weak self] error in self?.fail(error) }
        }
    }

    // MARK: - Transport

    public func play() {
        lock.lock()
        defer { lock.unlock() }
        if let at = lostAt, let item {
            do {
                try load(item)
            } catch {
                // Still no interface: stay paused where it was.
                self.item = item
                lostAt = at
                state = .paused
                emit.yield(.interfaceLost("Couldn't play: \(Self.describe(error))"))
                return
            }
            seek(toTakeFrame: at)
        }
        guard let session, state == .paused || state == .finished || state == .playing else { return }
        if state == .finished { seek(toTakeFrame: 0) }
        session.play()
        state = .playing
    }

    public func pause() {
        lock.lock()
        defer { lock.unlock() }
        guard let session, state == .playing else { return }
        session.pause()
        state = .paused
    }

    public func togglePlay() {
        lock.lock()
        defer { lock.unlock() }
        if state == .playing { pause() } else { play() }
    }

    public func jump(toFrame frame: Int) {
        lock.lock()
        defer { lock.unlock() }
        if let item, lostAt != nil {
            lostAt = min(max(frame, 0), item.lengthFrames)
            return
        }
        guard session != nil, !isFailed, state != .stopped else { return }
        seek(toTakeFrame: frame)
        if state == .finished { state = .paused }
    }

    public func jumpToStart() { jump(toFrame: 0) }

    /// Back (negative) or forward by `seconds` of the Take (#68), kept within it.
    public func skip(seconds: Double) {
        lock.lock()
        defer { lock.unlock() }
        guard let item else { return }
        jump(toFrame: position() + Int((seconds * item.sampleRate).rounded()))
    }

    /// To the first Marker after the position, or the end when there is none.
    public func nextMarker() {
        lock.lock()
        defer { lock.unlock() }
        guard let item else { return }
        let now = position()
        jump(toFrame: item.markers.sorted().first { $0 > now } ?? item.lengthFrames)
    }

    /// To the last Marker before the position, skipping one passed within `previousMarkerGrace`, or the start.
    public func previousMarker() {
        lock.lock()
        defer { lock.unlock() }
        guard let item else { return }
        let grace = Int(Self.previousMarkerGrace * item.sampleRate)
        let now = position()
        jump(toFrame: item.markers.sorted().last { $0 < now - grace } ?? 0)
    }

    public func stop() {
        lock.lock()
        defer { lock.unlock() }
        guard session != nil || state != .stopped else { return }
        unload()
        emit.yield(.stopped)
    }

    /// The interface went away or the output route changed (#6): pauses where it was and stops the output, so nothing
    /// plays on to the wrong output, and says so once. Play opens the interface again and goes on from the position.
    public func interfaceLost(_ why: String) {
        lock.lock()
        defer { lock.unlock() }
        guard session != nil, lostAt == nil, state == .playing || state == .paused else { return }
        let at = position()
        session?.pause()
        session?.stopFeeder()
        device?.stopOutput()
        lostAt = at
        state = .paused
        emit.yield(.interfaceLost(why))
    }

    // MARK: - Polling

    public func snapshot() -> PlaybackSnapshot {
        lock.lock()
        defer { lock.unlock() }
        if state == .playing, let session, session.isFinished {
            session.pause()
            state = .finished
            emit.yield(.finished)
        }
        var now = PlaybackSnapshot()
        now.state = state
        now.levels = session?.takeLevels() ?? []
        now.stemLevels = session?.takeStemLevels() ?? []
        now.output = device.map { .init(name: $0.name, sampleRate: $0.sampleRate, channelCount: $0.outputChannelCount) }
        guard let item else { return now }
        if let device {
            now.previewOffered = Self.offersPreview(outputs: device.outputChannelCount, usedChannels: item.stems.flatMap(\.usbChannels))
        }
        now.previewMixing = session?.isPreviewMix ?? false
        now.position = state == .finished ? item.lengthFrames : position()
        now.sampleRate = item.sampleRate
        now.seconds = Double(now.position) / item.sampleRate
        now.lengthSeconds = Double(item.lengthFrames) / item.sampleRate
        now.markers = item.markers.sorted()
        now.status = status
        return now
    }

    public func feed() {
        lock.lock()
        defer { lock.unlock() }
        guard feeding == .manual else { return }
        fill()
    }

    // MARK: - Inside (lock held)

    private var isFailed: Bool {
        if case .failed = state { return true }
        return false
    }

    /// Take frames played: the outputs' frames at the Take's rate, kept within the Take.
    private func position() -> Int {
        if let lostAt { return lostAt }
        guard let session, let item else { return 0 }
        return min(max(Int((Double(session.playedFrames) / ratio).rounded()), 0), item.lengthFrames)
    }

    /// Converted to output frames once, here, where audio enters the output (#31).
    private func seek(toTakeFrame frame: Int) {
        guard let session, let item else { return }
        let take = min(max(frame, 0), item.lengthFrames)
        do {
            try session.seek(toFrame: Int((Double(take) * ratio).rounded()))
        } catch {
            fail(error)
        }
    }

    private func fill() {
        guard let session, !isFailed else { return }
        do { try session.fill() } catch { fail(error) }
    }

    /// A read error, from `fill` or the feeder thread: reported once, never a silent stall.
    private func fail(_ error: Error) {
        lock.lock()
        defer { lock.unlock() }
        guard session != nil, !isFailed else { return }
        session?.pause()
        session?.stopFeeder()
        let why = "Couldn't read a Stem file. Check that the folder is still there, then press Play again."
        state = .failed(why)
        emit.yield(.failed(why))
    }

    private func unload() {
        device?.stopOutput()
        session?.stopFeeder()
        device = nil
        session = nil
        item = nil
        status = nil
        lostAt = nil
        state = .stopped
    }

    /// A Swift error's own description; a Foundation error's localized one.
    public static func describe(_ error: Error) -> String {
        type(of: error as Any) is NSError.Type ? error.localizedDescription : String(describing: error)
    }
}
