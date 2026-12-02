#if canImport(AVFAudio)
import AVFAudio
import Foundation

/// Reads a Stem file (Broadcast WAV, mono or a stereo pair) as planar Float, for the feeder thread.
public final class AudioFileStemReader: StemReading {
    public enum Failure: Error { case noBuffer }

    public let channelCount: Int
    private let file: AVAudioFile
    private let buffer: AVAudioPCMBuffer

    public init(url: URL, chunkFrames: Int = PlaybackSession.chunkFrames) throws {
        file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
        channelCount = Int(file.processingFormat.channelCount)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(chunkFrames)) else {
            throw Failure.noBuffer
        }
        self.buffer = buffer
    }

    /// The file's sample rate, to compare with the interface's.
    public var sampleRate: Double { file.processingFormat.sampleRate }

    public func read(into channels: [UnsafeMutablePointer<Float>], frames: Int) throws -> Int {
        let remaining = file.length - file.framePosition
        guard remaining > 0 else { return 0 }
        let wanted = min(Int64(frames), remaining, Int64(buffer.frameCapacity))
        try file.read(into: buffer, frameCount: AVAudioFrameCount(wanted))
        let n = Int(buffer.frameLength)
        guard n > 0, let data = buffer.floatChannelData else { return 0 }
        for c in 0..<min(channelCount, channels.count) { channels[c].update(from: data[c], count: n) }
        return n
    }

    public func seek(toFrame frame: Int) throws {
        file.framePosition = AVAudioFramePosition(min(max(frame, 0), Int(clamping: file.length)))
    }
}
#endif
