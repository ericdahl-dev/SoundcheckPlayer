#if canImport(Accelerate)
import Accelerate
#endif
import Synchronization

/// Each USB Channel's own level in the preview mix (#65), measured before the Stems are summed, so every Stem's lane
/// moves while they all play on one or two outputs.
///
/// The sum is made on the feeder, ahead of what's heard, so the feeder records each block's levels against the output
/// frames it covers, and a read takes the blocks the outputs have played since the last read. Storage is allocated once,
/// with the session: `record` uses only preallocated relaxed atomics, with no allocation, locks, disk or logging
/// (ADR 0002).
final class StemMeters: @unchecked Sendable {
    /// The block a level covers: 512 frames, about 11 ms at 48 kHz.
    static let blockFrames = 512
    /// Twice the read-ahead in blocks, so a block still to be read is never written over.
    static let slotCount = 2 * PlaybackSession.ringFrames / blockFrames

    /// One per USB Channel, from channel 1 to the last with a Stem.
    let channelCount: Int
    /// Per slot: the first output frame it covers (-1 while it's written) and how many.
    private let starts: UnsafeMutablePointer<Atomic<Int>>
    private let counts: UnsafeMutablePointer<Atomic<Int>>
    /// Per slot and channel: the peak (`Float` bits, high half) and average magnitude (low half) in one word.
    private let levels: UnsafeMutablePointer<Atomic<UInt64>>
    /// The feeder's next slot. Only the feeder touches it.
    private var next = 0
    /// The output frame read up to. Only the reader touches it.
    private var readTo = 0

    init(channelCount: Int) {
        self.channelCount = channelCount
        starts = .allocate(capacity: Self.slotCount)
        counts = .allocate(capacity: Self.slotCount)
        levels = .allocate(capacity: max(Self.slotCount * channelCount, 1))
        for slot in 0..<Self.slotCount {
            (starts + slot).initialize(to: Atomic(-1))
            (counts + slot).initialize(to: Atomic(0))
        }
        for i in 0..<Self.slotCount * channelCount { (levels + i).initialize(to: Atomic(0)) }
    }

    deinit {
        starts.deinitialize(count: Self.slotCount)
        starts.deallocate()
        counts.deinitialize(count: Self.slotCount)
        counts.deallocate()
        levels.deinitialize(count: Self.slotCount * channelCount)
        levels.deallocate()
    }

    /// Records `frames` frames starting at output frame `start`, one block at a time. `channel(c)` gives channel `c`'s
    /// (from 0) samples and how many of them are real (a Stem that ended sooner has fewer), or nil for no Stem.
    /// Feeder only; real-time safe.
    func record(start: Int, frames: Int, channel: (Int) -> (samples: UnsafePointer<Float>, valid: Int)?) {
        guard channelCount > 0 else { return }
        var offset = 0
        while offset < frames {
            let n = min(Self.blockFrames, frames - offset)
            let slot = next
            next = (next + 1) % Self.slotCount
            starts[slot].store(-1, ordering: .releasing)
            for c in 0..<channelCount {
                var peak: Float = 0
                var mean: Float = 0
                if let (samples, valid) = channel(c), valid > offset {
                    let real = min(n, valid - offset)
                    Self.measure(samples + offset, count: real, peak: &peak, mean: &mean)
                    mean = mean * Float(real) / Float(n)
                }
                levels[slot * channelCount + c].store(UInt64(peak.bitPattern) << 32 | UInt64(mean.bitPattern), ordering: .relaxed)
            }
            counts[slot].store(n, ordering: .relaxed)
            starts[slot].store(start + offset, ordering: .releasing)
            offset += n
        }
    }

    /// Each channel's peak and average over the output frames played since the last call, up to `played`. After a jump
    /// back, reading starts again from there. Never on the audio thread.
    func take(playedTo played: Int) -> [OutputLevel] {
        if played < readTo { readTo = played }
        var peaks = [Float](repeating: 0, count: channelCount)
        var sums = [Float](repeating: 0, count: channelCount)
        var frames = 0
        for slot in 0..<Self.slotCount {
            let start = starts[slot].load(ordering: .acquiring)
            guard start >= 0 else { continue }
            let overlap = min(start + counts[slot].load(ordering: .relaxed), played) - max(start, readTo)
            guard overlap > 0 else { continue }
            frames += overlap
            for c in 0..<channelCount {
                let packed = levels[slot * channelCount + c].load(ordering: .relaxed)
                peaks[c] = max(peaks[c], Float(bitPattern: UInt32(packed >> 32)))
                sums[c] += Float(bitPattern: UInt32(truncatingIfNeeded: packed)) * Float(overlap)
            }
        }
        readTo = max(readTo, played)
        return (0..<channelCount).map { c in
            OutputLevel(peak: peaks[c], meanRectified: frames > 0 ? sums[c] / Float(frames) : 0, frames: peaks[c] > 0 || sums[c] > 0 ? frames : 0)
        }
    }

    /// After a jump to output frame `frame` (#81): forgets every block read ahead from before it, so the frames jumped
    /// over (or, jumping back, played twice) never reach the meters, and reading goes on from `frame`. Paused, the
    /// meters stay at rest. Called by the seek, with the feeder held off and on the reader's side; never on the audio
    /// thread.
    func restart(at frame: Int) {
        for slot in 0..<Self.slotCount { starts[slot].store(-1, ordering: .releasing) }
        readTo = frame
    }

    private static func measure(_ samples: UnsafePointer<Float>, count: Int, peak: inout Float, mean: inout Float) {
        #if canImport(Accelerate)
        vDSP_maxmgv(samples, 1, &peak, vDSP_Length(count))
        vDSP_meamgv(samples, 1, &mean, vDSP_Length(count))
        #else
        var sum: Float = 0
        for i in 0..<count {
            peak = max(peak, abs(samples[i]))
            sum += abs(samples[i])
        }
        mean = sum / Float(count)
        #endif
    }
}
