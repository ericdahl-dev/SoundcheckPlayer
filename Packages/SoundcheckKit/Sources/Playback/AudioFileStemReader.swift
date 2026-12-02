#if canImport(AVFAudio)
@preconcurrency import AVFAudio
import Foundation

/// Reads a Stem file (Broadcast WAV, mono or a stereo pair) as planar Float, for the feeder thread, at the output's
/// sample rate. A Take recorded at another rate (44.1 kHz played into a mixer at 96 kHz, say) is converted as it is
/// read, here on the feeder thread, never on the audio thread. SoundcheckPlayer never asks the interface to change its
/// rate: the mixer's clock belongs to the gig.
///
/// Frames are counted at the output rate: `read` returns output frames and `seek(toFrame:)` takes an output frame.
public final class AudioFileStemReader: StemReading {
    public enum Failure: Error { case noBuffer, noConverter }

    public let channelCount: Int
    /// The rate the file was recorded at.
    public let fileSampleRate: Double
    /// The rate `read` delivers.
    public let outputSampleRate: Double
    private let file: AVAudioFile
    /// What `read` hands back: at `outputSampleRate`.
    private let buffer: AVAudioPCMBuffer
    /// Set only when the rates differ: the converter and the file-rate buffer it reads from.
    private let converter: AVAudioConverter?
    private let fileBuffer: AVAudioPCMBuffer?
    private var fileEnded = false
    /// With a converter, output already converted but not yet handed out starts here in `buffer`.
    private var carry = 0

    /// - Parameter outputSampleRate: the interface's rate; nil or the file's own rate reads the file as it is.
    public init(url: URL, outputSampleRate: Double? = nil, chunkFrames: Int = PlaybackSession.chunkFrames) throws {
        file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
        let fileFormat = file.processingFormat
        channelCount = Int(fileFormat.channelCount)
        fileSampleRate = fileFormat.sampleRate
        let rate = outputSampleRate ?? fileFormat.sampleRate
        self.outputSampleRate = rate
        guard let outFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: rate,
                                            channels: fileFormat.channelCount, interleaved: false),
              let buffer = AVAudioPCMBuffer(pcmFormat: outFormat, frameCapacity: AVAudioFrameCount(chunkFrames)) else {
            throw Failure.noBuffer
        }
        self.buffer = buffer
        if rate == fileFormat.sampleRate {
            converter = nil
            fileBuffer = nil
        } else {
            guard let converter = AVAudioConverter(from: fileFormat, to: outFormat) else { throw Failure.noConverter }
            converter.sampleRateConverterAlgorithm = AVSampleRateConverterAlgorithm_Mastering
            converter.sampleRateConverterQuality = AVAudioQuality.max.rawValue
            // Enough file frames for one chunk of output, with room to spare, whichever way the rate goes.
            let fileFrames = Int((Double(chunkFrames) * fileFormat.sampleRate / rate).rounded(.up)) + 64
            guard let fileBuffer = AVAudioPCMBuffer(pcmFormat: fileFormat, frameCapacity: AVAudioFrameCount(fileFrames)) else {
                throw Failure.noBuffer
            }
            self.converter = converter
            self.fileBuffer = fileBuffer
        }
    }

    /// The file's sample rate, to compare with the interface's.
    public var sampleRate: Double { fileSampleRate }

    public func read(into channels: [UnsafeMutablePointer<Float>], frames: Int) throws -> Int {
        let start: Int
        let n: Int
        if let converter, let fileBuffer {
            // The converter fills a whole buffer at a time; what isn't asked for now is handed out next time.
            if carry >= Int(buffer.frameLength) {
                buffer.frameLength = 0
                carry = 0
                try convert(with: converter, from: fileBuffer)
            }
            start = carry
            n = min(frames, Int(buffer.frameLength) - carry)
            carry += max(n, 0)
        } else {
            buffer.frameLength = 0
            let remaining = file.length - file.framePosition
            guard remaining > 0 else { return 0 }
            try file.read(into: buffer, frameCount: AVAudioFrameCount(min(Int64(frames), Int64(buffer.frameCapacity), remaining)))
            start = 0
            n = Int(buffer.frameLength)
        }
        guard n > 0, let data = buffer.floatChannelData else { return 0 }
        for c in 0..<min(channelCount, channels.count) { channels[c].update(from: data[c] + start, count: n) }
        return n
    }

    /// Fills `buffer` with converted output, reading the file as the converter asks.
    private func convert(with converter: AVAudioConverter, from fileBuffer: AVAudioPCMBuffer) throws {
        // AVFAudio marks the input block @Sendable, but `convert` calls it synchronously, on this (the feeder) thread,
        // before returning: nothing here is shared with another thread.
        nonisolated(unsafe) var failure: Error?
        nonisolated(unsafe) let reader = self
        nonisolated(unsafe) let fileBuffer = fileBuffer
        let status = converter.convert(to: buffer, error: nil) { packets, inputStatus in
            reader.supply(into: fileBuffer, packets: packets, status: inputStatus, failure: &failure)
        }
        if let failure { throw failure }
        if status == .error { throw Failure.noConverter }
    }

    /// The converter's input: the next file frames into `fileBuffer`, or the end.
    private func supply(into fileBuffer: AVAudioPCMBuffer, packets: AVAudioPacketCount,
                        status inputStatus: UnsafeMutablePointer<AVAudioConverterInputStatus>, failure: inout Error?) -> AVAudioBuffer? {
        if fileEnded {
            inputStatus.pointee = .endOfStream
            return nil
        }
        let remaining = file.length - file.framePosition
        guard remaining > 0 else {
            fileEnded = true
            inputStatus.pointee = .endOfStream
            return nil
        }
        let count = min(Int64(packets), Int64(fileBuffer.frameCapacity), remaining)
        do {
            try file.read(into: fileBuffer, frameCount: AVAudioFrameCount(count))
        } catch {
            failure = error
            inputStatus.pointee = .endOfStream
            return nil
        }
        inputStatus.pointee = .haveData
        return fileBuffer
    }

    public func seek(toFrame frame: Int) throws {
        let fileFrame = Int((Double(max(frame, 0)) * fileSampleRate / outputSampleRate).rounded())
        file.framePosition = AVAudioFramePosition(min(fileFrame, Int(clamping: file.length)))
        fileEnded = false
        buffer.frameLength = 0
        carry = 0
        converter?.reset()
    }
}
#endif
