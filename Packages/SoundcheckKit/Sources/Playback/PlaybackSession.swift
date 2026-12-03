import AudioIO
import Foundation
import Synchronization

/// Plays a Take's Stems out of an `AudioOutputDevice`, each to the output of the USB Channel it was recorded from (#3).
///
/// A feeder (a thread of its own, or `fill()` called directly) reads every Stem ahead into one lock-free ring per output;
/// the output handler only reads those rings, so the audio thread never touches the disk, allocates or locks (ADR 0002).
/// The feeder writes the same frames to every ring and only then counts them as ready; the handler reads only frames
/// that are ready, the same number from each ring, so the outputs stay sample-aligned. Paused, the handler plays
/// silence and reads nothing, so resuming goes on from the exact frame it stopped at.
///
/// A jump (`seek(toFrame:)`, #4) moves every Stem's reader, then asks the audio thread to drop what is waiting in the
/// rings, which only the audio thread may do. Until it has, the feeder writes nothing new, so nothing from before the
/// jump plays after it and the first frame played is the exact frame jumped to.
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
    /// In the preview (#39): for each Stem, each channel's outputs and the gain it's added at. Empty otherwise.
    private let mixRoutes: [[[(output: Int, gain: Float)]]]
    /// In the preview: one sum per output, `chunkFrames` long, mixed by the feeder before it writes the rings.
    private let mixBuffers: [UnsafeMutablePointer<Float>]
    /// In the preview: each Stem's own level before the sum (#65), and for each USB Channel (from 0) the Stem and
    /// channel feeding it, first Stem first.
    private let stemMeters: StemMeters?
    private let meterSources: [(stem: Int, channel: Int)?]
    /// The preview limiter's gain, carried from one chunk to the next. Only `fill()` touches it, under `fillLock`.
    private var limiterGain: Float = 1

    /// What the audio thread shares with the rest: a class, since atomics can't be copied into the handler.
    private final class Transport: Sendable {
        let paused = Atomic<Bool>(true)
        /// The frame (at the output's rate) the outputs have played up to.
        let played = Atomic<Int>(0)
        /// Frames written to every ring since the session began, counted once all rings have them. Only the feeder
        /// stores it.
        let ready = Atomic<Int>(0)
        /// Frames read from every ring since the session began. Only the audio thread stores it.
        let consumed = Atomic<Int>(0)
        /// A jump is asked for by moving `jumpAsked` on; the audio thread answers by dropping what's in the rings,
        /// setting `played` to `jumpTarget` and storing the same number in `jumpDone`.
        let jumpAsked = Atomic<Int>(0)
        let jumpDone = Atomic<Int>(0)
        let jumpTarget = Atomic<Int>(0)

        var jumpPending: Bool { jumpAsked.load(ordering: .acquiring) != jumpDone.load(ordering: .acquiring) }
    }
    private let transport = Transport()
    /// Each output's level as it plays, for the meters (#25).
    private let meters: OutputMeters
    /// The frame (at the output's rate) the feeder has read up to.
    private let fed = Atomic<Int>(0)
    private let readAllStems = Atomic<Bool>(false)
    private let stopFeeding = Atomic<Bool>(false)
    /// Held by `fill()` and `seek(toFrame:)`, so a jump never lands in the middle of a read-ahead.
    private let fillLock = NSLock()
    private let feederLock = NSLock()
    private var feeder: Thread?

    /// Every Stem mixed to the outputs (#39), for prep on a phone or headphones; false plays each on its own channel.
    public let isPreviewMix: Bool

    /// The level each Stem plays at in the preview (#39): 1/√N for N Stems, −12 dB each for 16. Uncorrelated Stems
    /// add up in power, so the sum sits near the level of one Stem; Stems loud in phase can pass full scale, and the
    /// limiter below catches them. Fixed, worked out before playing.
    public static func previewGain(stemCount: Int) -> Float { 1 / Float(max(stemCount, 1)).squareRoot() }

    /// The preview limiter's ceiling (#39): −0.3 dBFS. A peak limiter on the feeder, linked across both sides so the
    /// stereo image holds. Attack is instant: a sample over the ceiling turns the gain down to exactly the ceiling,
    /// so nothing passes it, with no look-ahead. Release goes back toward unity gain with `previewLimitRelease`.
    /// Under the ceiling the gain stays at exactly 1, so quiet material passes untouched.
    public static let previewLimitThreshold: Float = 0.966_051  // 10^(−0.3/20)
    /// The release's per-sample step toward unity: a time constant of 2400 samples, 50 ms at 48 kHz (25 ms at 96).
    public static let previewLimitRelease: Float = 1 / 2400

    public init(stems: [PlaybackStem], outputChannelCount: Int, previewMix: Bool = false) {
        isPreviewMix = previewMix
        self.stems = stems
        self.outputChannelCount = outputChannelCount
        var rings = [MonitorRing?](repeating: nil, count: outputChannelCount)
        var unplayable: [Int] = []
        if previewMix {
            // Every Stem goes to the first one or two outputs: a mono Stem to both sides, a stereo pair left and right,
            // and both channels of a pair summed at half level on a single output. Nothing is unplayable.
            let sides = min(outputChannelCount, 2)
            for index in 0..<sides { rings[index] = MonitorRing(capacity: Self.ringFrames) }
            let gain = Self.previewGain(stemCount: stems.count)
            routes = stems.map { _ in [] }
            mixRoutes = stems.map { stem in
                let channels = min(stem.reader.channelCount, max(stem.usbChannels.count, 1))
                return (0..<channels).map { c -> [(output: Int, gain: Float)] in
                    if sides == 1 { return [(0, gain / Float(channels))] }
                    if channels == 1 { return (0..<sides).map { ($0, gain) } }
                    return c < sides ? [(c, gain)] : []
                }
            }
        } else {
            routes = stems.map { stem in
                stem.usbChannels.prefix(stem.reader.channelCount).map { usb -> Int? in
                    let index = usb - 1
                    guard (0..<outputChannelCount).contains(index) else { unplayable.append(usb); return nil }
                    if rings[index] == nil { rings[index] = MonitorRing(capacity: Self.ringFrames) }
                    return index
                }
            }
            mixRoutes = []
        }
        self.rings = rings
        meters = OutputMeters(outputCount: outputChannelCount)
        if previewMix {
            let last = stems.flatMap(\.usbChannels).max() ?? 0
            var sources = [(stem: Int, channel: Int)?](repeating: nil, count: max(last, 0))
            for (s, stem) in stems.enumerated() {
                for (c, usb) in stem.usbChannels.prefix(max(stem.reader.channelCount, 1)).enumerated()
                where usb >= 1 && sources[usb - 1] == nil {
                    sources[usb - 1] = (s, c)
                }
            }
            meterSources = sources
            stemMeters = StemMeters(channelCount: sources.count)
        } else {
            meterSources = []
            stemMeters = nil
        }
        unplayableUSBChannels = unplayable.sorted()
        scratch = stems.map { stem in
            (0..<max(stem.reader.channelCount, 1)).map { _ in
                let buffer = UnsafeMutablePointer<Float>.allocate(capacity: Self.chunkFrames)
                buffer.initialize(repeating: 0, count: Self.chunkFrames)
                return buffer
            }
        }
        mixBuffers = (0..<(previewMix ? min(outputChannelCount, 2) : 0)).map { _ in
            let buffer = UnsafeMutablePointer<Float>.allocate(capacity: Self.chunkFrames)
            buffer.initialize(repeating: 0, count: Self.chunkFrames)
            return buffer
        }
        silence = .allocate(capacity: Self.chunkFrames)
        silence.initialize(repeating: 0, count: Self.chunkFrames)
    }

    deinit {
        stopFeeder()
        scratch.flatMap { $0 }.forEach { $0.deallocate() }
        mixBuffers.forEach { $0.deallocate() }
        silence.deallocate()
    }

    // MARK: - Transport

    public var isPlaying: Bool { !transport.paused.load(ordering: .relaxed) }
    public func play() { transport.paused.store(false, ordering: .releasing) }
    public func pause() { transport.paused.store(true, ordering: .releasing) }

    /// The frame (at the output's rate) the outputs have played up to; right after a jump, the frame jumped to.
    /// PlaybackController turns these into Take frames (#31).
    public var playedFrames: Int {
        transport.jumpPending ? transport.jumpTarget.load(ordering: .acquiring) : transport.played.load(ordering: .acquiring)
    }
    /// The frame (at the output's rate) read from the Stems into the rings so far.
    public var fedFrames: Int { fed.load(ordering: .acquiring) }
    /// Every Stem has been read to its end and everything read has played.
    public var isFinished: Bool {
        !transport.jumpPending && readAllStems.load(ordering: .acquiring) && playedFrames >= fedFrames
    }

    /// Jumps to output frame `frame` (#4), playing or paused. The outputs go on from exactly that frame; until the
    /// read-ahead catches up they play silence and the position stays put. Never on the audio thread.
    public func seek(toFrame frame: Int) throws {
        let target = max(frame, 0)
        fillLock.lock()
        defer { fillLock.unlock() }
        for stem in stems { try stem.reader.seek(toFrame: target) }
        fed.store(target, ordering: .releasing)
        readAllStems.store(false, ordering: .releasing)
        stemMeters?.restart(at: target)
        transport.jumpTarget.store(target, ordering: .releasing)
        transport.jumpAsked.add(1, ordering: .releasing)
    }

    // MARK: - Output (the audio thread)

    /// The handler for `AudioOutputDevice.start(output:)`. Made in a static function, so it carries no actor isolation
    /// for Swift 6 to check on the audio thread.
    public func makeOutputHandler() -> AudioOutputHandler {
        Self.handler(rings: rings, transport: transport, meters: meters)
    }

    /// Each output's peak and average level since the last call (#25): silence while paused, as nothing plays.
    public func takeLevels() -> [OutputLevel] { meters.take() }

    /// In the preview mix (#65): each USB Channel's own level, before the sum, over what has played since the last
    /// call; one per channel up to the last with a Stem. Empty with the preview off.
    public func takeStemLevels() -> [OutputLevel] { stemMeters?.take(playedTo: playedFrames) ?? [] }

    private static func handler(rings: [MonitorRing?], transport: Transport, meters: OutputMeters) -> AudioOutputHandler {
        // The array is never changed after init, so reading it on the audio thread neither allocates nor locks.
        return { block in
            let asked = transport.jumpAsked.load(ordering: .acquiring)
            if asked != transport.jumpDone.load(ordering: .relaxed) {
                // The feeder writes nothing while a jump waits, so everything in the rings is from before it.
                for ring in rings { ring?.drain() }
                transport.consumed.store(transport.ready.load(ordering: .acquiring), ordering: .relaxed)
                transport.played.store(transport.jumpTarget.load(ordering: .acquiring), ordering: .releasing)
                transport.jumpDone.store(asked, ordering: .releasing)
            }
            guard !transport.paused.load(ordering: .acquiring) else { return }  // the buffers arrive zeroed: silence
            let consumed = transport.consumed.load(ordering: .relaxed)
            let n = min(block.frameCount, transport.ready.load(ordering: .acquiring) - consumed)
            guard n > 0 else { return }
            let count = min(block.channelCount, rings.count)
            for index in 0..<count {
                guard let ring = rings[index] else { continue }
                ring.read(into: block.channels[index], count: n, latencyLimit: .max)
                // Measured where it leaves for the output (#25): preallocated atomics, no locks (ADR 0002).
                meters.record(UnsafePointer(block.channels[index]), count: n, output: index)
            }
            transport.consumed.store(consumed + n, ordering: .relaxed)
            transport.played.add(n, ordering: .releasing)
        }
    }

    // MARK: - Feeding (never the audio thread)

    /// Reads ahead into the rings until they are full or every Stem is at its end. Returns the frames added. Adds
    /// nothing while a jump waits for the audio thread.
    @discardableResult
    public func fill() throws -> Int {
        fillLock.lock()
        defer { fillLock.unlock() }
        guard !transport.jumpPending else { return 0 }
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
            if isPreviewMix {
                // The preview's sum (#39), here on the feeder, never the audio thread. A Stem that ended sooner adds
                // nothing past its end. Each Stem's own level is kept first, against the frames it will play at.
                stemMeters?.record(start: fed.load(ordering: .relaxed), frames: longest) { usb in
                    guard let source = meterSources[usb] else { return nil }
                    return (UnsafePointer(scratch[source.stem][source.channel]), counts[source.stem])
                }
                for buffer in mixBuffers { buffer.update(repeating: 0, count: longest) }
                for (s, channels) in mixRoutes.enumerated() {
                    for (c, outputs) in channels.enumerated() {
                        let source = scratch[s][c]
                        for (output, gain) in outputs {
                            let sum = mixBuffers[output]
                            for i in 0..<counts[s] { sum[i] += gain * source[i] }
                        }
                    }
                }
                limit(frames: longest)
                for (index, buffer) in mixBuffers.enumerated() { rings[index]?.write(buffer, count: longest) }
                transport.ready.add(longest, ordering: .releasing)
                fed.add(longest, ordering: .releasing)
                added += longest
                continue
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
            // Only now, with every ring written, may the audio thread read these frames.
            transport.ready.add(longest, ordering: .releasing)
            fed.add(longest, ordering: .releasing)
            added += longest
        }
        return added
    }

    /// The preview's peak limiter (#39), on the mixed sums in place; see `previewLimitThreshold`. Feeder only.
    private func limit(frames: Int) {
        let ceiling = Self.previewLimitThreshold
        var gain = limiterGain
        for i in 0..<frames {
            var peak: Float = 0
            for buffer in mixBuffers { peak = max(peak, abs(buffer[i])) }
            let target = peak > ceiling ? ceiling / peak : 1
            // Never above the target, so never past the ceiling; rising back slowly, never past it either.
            gain = target < gain ? target : gain + (target - gain) * Self.previewLimitRelease
            if gain != 1 { for buffer in mixBuffers { buffer[i] *= gain } }
        }
        limiterGain = gain
    }

    /// Starts a feeder thread that keeps the rings topped up until `stopFeeder()`. It stays on after the Stems end, so
    /// a jump back plays again.
    public func startFeeder(onError: @escaping @Sendable (Error) -> Void = { _ in }) {
        feederLock.lock()
        defer { feederLock.unlock() }
        guard feeder == nil else { return }
        stopFeeding.store(false, ordering: .releasing)
        let thread = Thread { [weak self] in
            while let self, !self.stopFeeding.load(ordering: .acquiring) {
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
