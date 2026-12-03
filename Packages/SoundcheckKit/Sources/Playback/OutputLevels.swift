/// One output's level over the time since the last read (#25): what ShowKit's meters take as a `ChannelLevel`.
public struct OutputLevel: Equatable, Sendable {
    /// Largest magnitude, 0...1 of full scale.
    public var peak: Float
    /// Average of the magnitudes, 0...1 of full scale, which the VU reading is made from; 0 when there were no frames.
    public var meanRectified: Float
    public var frames: Int

    public init(peak: Float, meanRectified: Float, frames: Int) {
        self.peak = peak
        self.meanRectified = meanRectified
        self.frames = frames
    }
}

#if canImport(Accelerate)
import Accelerate
#endif
import Synchronization

/// Each output's peak and average level, measured on the audio thread as it plays and read by the screen (#25), the
/// way ShowRecorder measures its inputs.
///
/// Storage is allocated once, with the session. `record(_:count:output:)` is real-time safe: no allocation, no locks,
/// only relaxed atomics (ADR 0002).
final class OutputMeters: @unchecked Sendable {
    let outputCount: Int
    /// Linear peak magnitudes, stored as `Float` bit patterns.
    private let peaks: UnsafeMutablePointer<Atomic<UInt32>>
    /// Per output, the sum of the magnitudes (`Float` bits, high half) and the frame count (low half) in one word, so
    /// a read takes both together and they never come from different moments.
    private let sums: UnsafeMutablePointer<Atomic<UInt64>>

    init(outputCount: Int) {
        self.outputCount = outputCount
        peaks = .allocate(capacity: max(outputCount, 1))
        sums = .allocate(capacity: max(outputCount, 1))
        for output in 0..<outputCount {
            (peaks + output).initialize(to: Atomic(0))
            (sums + output).initialize(to: Atomic(0))
        }
    }

    deinit {
        peaks.deinitialize(count: outputCount)
        peaks.deallocate()
        sums.deinitialize(count: outputCount)
        sums.deallocate()
    }

    /// Adds `count` samples sent to `output`. Real-time safe.
    func record(_ samples: UnsafePointer<Float>, count: Int, output: Int) {
        guard output < outputCount, count > 0 else { return }
        var peak: Float = 0
        var mean: Float = 0
        #if canImport(Accelerate)
        // One C call each: no generic iteration, which in debug builds takes a runtime lock per frame.
        vDSP_maxmgv(samples, 1, &peak, vDSP_Length(count))
        vDSP_meamgv(samples, 1, &mean, vDSP_Length(count))
        #else
        var sum: Float = 0
        var i = 0
        while i < count {
            let magnitude = abs(samples[i])
            peak = max(peak, magnitude)
            sum += magnitude
            i += 1
        }
        mean = sum / Float(count)
        #endif
        raise(output, to: peak)
        accumulate(output, sum: mean * Float(count), frames: UInt32(truncatingIfNeeded: count))
    }

    /// Returns each output's peak, average level and frame count since the last call, and resets them.
    func take() -> [OutputLevel] {
        (0..<outputCount).map { output in
            let peak = Float(bitPattern: peaks[output].exchange(0, ordering: .relaxed))
            let packed = sums[output].exchange(0, ordering: .relaxed)
            let frames = Int(packed & 0xFFFF_FFFF)
            let sum = Float(bitPattern: UInt32(packed >> 32))
            return OutputLevel(peak: peak, meanRectified: frames > 0 ? sum / Float(frames) : 0, frames: frames)
        }
    }

    private func accumulate(_ output: Int, sum: Float, frames: UInt32) {
        var current = sums[output].load(ordering: .relaxed)
        while true {
            let total = Float(bitPattern: UInt32(current >> 32)) + sum
            let count = UInt32(truncatingIfNeeded: current) &+ frames
            let desired = UInt64(total.bitPattern) << 32 | UInt64(count)
            let (exchanged, original) = sums[output].compareExchange(expected: current, desired: desired, ordering: .relaxed)
            if exchanged { return }
            current = original
        }
    }

    private func raise(_ output: Int, to peak: Float) {
        var current = peaks[output].load(ordering: .relaxed)
        while Float(bitPattern: current) < peak {
            let (exchanged, original) = peaks[output].compareExchange(expected: current, desired: peak.bitPattern, ordering: .relaxed)
            if exchanged { return }
            current = original
        }
    }
}
