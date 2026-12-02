import AudioIO
import Foundation
import Synchronization

/// Plays a Take's Stems out of an `AudioOutputDevice`, each to the output of the USB Channel it was recorded from (#3).
///
/// A feeder (a thread of its own, or `fill()` called directly) reads every Stem ahead into one lock-free ring per output;
/// the output handler only reads those rings, so the audio thread never touches the disk, allocates or locks (ADR 0002).
/// The feeder always writes the same number of frames to every ring and the handler always reads the same number
/// from each, so the outputs stay sample-aligned. Paused, the handler plays silence and reads nothing, so resuming
/// goes on from the exact frame it stopped at.
public final class PlaybackSession: @unchecked Sendable {
    /// Read-ahead per output: about 2.7 s at 48 kHz.
    public static let ringFrames = 1 << 17
    /// How much the feeder reads from each Stem at a time.
    public static let chunkFrames = 4096

    /// USB Channels the Take has but the interface has no output for. They don't play.
    public let unplayableUSBChannels: [Int]
    public let outputChannelCount: Int

    private let stems: [PlaybackStem]
    /// For each Stem, the output index (from 0) each of its channels goes to, or nil when there's no such output.
    private let routes: [[Int?]]
    /// One ring per output that a Stem feeds; nil for outputs with nothing to play. Fixed after init.
    private let rings: [MonitorRing?]
    /// The feeder's read buffers: per Stem, per channel, `chunkFrames` long. Only the feeder uses them.
    private let scratch: [[UnsafeMutablePointer<Float>]]
    private let silence: UnsafeMutablePointer<Float>

    /// What the audio thread shares with the rest: a class, since atomics can't be copied into the handler.
    private final class Transport: Sendable {
        let paused = Atomic<Bool>(true)
        let played = Atomic<Int>(0)
    }
    private let transport = Transport()
    private let fed = Atomic<Int>(0)
    private let readAllStems = Atomic<Bool>(false)
    private let stopFeeding = Atomic<Bool>(false)
    private let feederLock = NSLock()
    private var feeder: Thread?

    public init(stems: [PlaybackStem], outputChannelCount: Int) {
        self.stems = stems
        self.outputChannelCount = outputChannelCount
        var rings = [MonitorRing?](repeating: nil, count: outputChannelCount)
        var unplayable: [Int] = []
        routes = stems.map { stem in
            stem.usbChannels.prefix(stem.reader.channelCount).map { usb -> Int? in
                let index = usb - 1
                guard (0..<outputChannelCount).contains(index) else { unplayable.append(usb); return nil }
                if rings[index] == nil { rings[index] = MonitorRing(capacity: Self.ringFrames) }
                return index
            }
        }
        self.rings = rings
        unplayableUSBChannels = unplayable.sorted()
        scratch = stems.map { stem in
            (0..<max(stem.reader.channelCount, 1)).map { _ in
                let buffer = UnsafeMutablePointer<Float>.allocate(capacity: Self.chunkFrames)
                buffer.initialize(repeating: 0, count: Self.chunkFrames)
                return buffer
            }
        }
        silence = .allocate(capacity: Self.chunkFrames)
        silence.initialize(repeating: 0, count: Self.chunkFrames)
    }

    deinit {
        stopFeeder()
        scratch.flatMap { $0 }.forEach { $0.deallocate() }
        silence.deallocate()
    }

    // MARK: - Transport

    public var isPlaying: Bool { !transport.paused.load(ordering: .relaxed) }
    public func play() { transport.paused.store(false, ordering: .releasing) }
    public func pause() { transport.paused.store(true, ordering: .releasing) }

    /// Frames the outputs have played since the start.
    public var playedFrames: Int { transport.played.load(ordering: .acquiring) }
    /// Frames read from the Stems into the rings so far.
    public var fedFrames: Int { fed.load(ordering: .acquiring) }
    /// Every Stem has been read to its end and everything read has played.
    public var isFinished: Bool { readAllStems.load(ordering: .acquiring) && playedFrames >= fedFrames }

    // MARK: - Output (the audio thread)

    /// The handler for `AudioOutputDevice.start(output:)`. Made in a static function, so it carries no actor isolation
    /// for Swift 6 to check on the audio thread.
    public func makeOutputHandler() -> AudioOutputHandler {
        Self.handler(rings: rings, transport: transport)
    }

    private static func handler(rings: [MonitorRing?], transport: Transport) -> AudioOutputHandler {
        // The array is never changed after init, so reading it on the audio thread neither allocates nor locks.
        return { block in
            guard !transport.paused.load(ordering: .acquiring) else { return }  // the buffers arrive zeroed: silence
            let count = min(block.channelCount, rings.count)
            for index in 0..<count {
                rings[index]?.read(into: block.channels[index], count: block.frameCount, latencyLimit: .max)
            }
            transport.played.add(block.frameCount, ordering: .releasing)
        }
    }

    // MARK: - Feeding (never the audio thread)

    /// Reads ahead into the rings until they are full or every Stem is at its end. Returns the frames added.
    @discardableResult
    public func fill() throws -> Int {
        var added = 0
        let chunk = Self.chunkFrames
        while !readAllStems.load(ordering: .relaxed), rings.allSatisfy({ $0 == nil || $0!.capacity - $0!.availableFrames >= chunk }) {
            var longest = 0
            var counts = [Int](repeating: 0, count: stems.count)
            for (s, stem) in stems.enumerated() {
                let n = try stem.reader.read(into: scratch[s], frames: chunk)
                counts[s] = n
                longest = max(longest, n)
            }
            guard longest > 0 else {
                readAllStems.store(true, ordering: .releasing)
                break
            }
            // Every ring gets exactly `longest` frames: a Stem that ended sooner is padded with silence, and outputs
            // with no Stem get none at all, so all rings stay in step.
            var wrote = [Bool](repeating: false, count: rings.count)
            for (s, route) in routes.enumerated() {
                for (c, output) in route.enumerated() {
                    guard let output, let ring = rings[output], !wrote[output] else { continue }
                    let buffer = scratch[s][c]
                    if counts[s] < longest { (buffer + counts[s]).update(repeating: 0, count: longest - counts[s]) }
                    ring.write(buffer, count: longest)
                    wrote[output] = true
                }
            }
            for (index, ring) in rings.enumerated() where ring != nil && !wrote[index] {
                ring!.write(silence, count: longest)
            }
            fed.add(longest, ordering: .releasing)
            added += longest
        }
        return added
    }

    /// Starts a feeder thread that keeps the rings topped up until every Stem is read or `stopFeeder()`.
    public func startFeeder(onError: @escaping @Sendable (Error) -> Void = { _ in }) {
        feederLock.lock()
        defer { feederLock.unlock() }
        guard feeder == nil else { return }
        stopFeeding.store(false, ordering: .releasing)
        let thread = Thread { [weak self] in
            while let self, !self.stopFeeding.load(ordering: .acquiring), !self.readAllStems.load(ordering: .acquiring) {
                do { try self.fill() } catch { onError(error); return }
                Thread.sleep(forTimeInterval: 0.01)
            }
        }
        thread.name = "SoundcheckPlayer feeder"
        thread.qualityOfService = .userInitiated
        feeder = thread
        thread.start()
    }

    public func stopFeeder() {
        stopFeeding.store(true, ordering: .releasing)
        feederLock.lock()
        feeder = nil
        feederLock.unlock()
    }
}
