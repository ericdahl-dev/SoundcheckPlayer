#if canImport(AVFAudio)
import AVFAudio
import Foundation
import Testing

@testable import Playback

/// Stems from a DAW come in many formats (#23, slice 2; Eric, 2026-12-02: "Apple lossless or AAC"). Each must play at
/// the interface's rate from any common rate, keeping length, level and pitch. Written before any format work, so a
/// failure here is a format the reader doesn't handle yet. macOS only: AVFAudio.
@Suite("Stem formats at the common rates")
struct StemFormatTests {
    enum Format: String, CaseIterable, CustomTestStringConvertible {
        case wav24, wavFloat, aiff24, cafFloat, alac, aac, flac, mp3

        var testDescription: String { rawValue }
        var isLossy: Bool { self == .aac || self == .mp3 }

        /// The rates a file in this format can be at: MP3 stops at 48 kHz.
        var rates: [Double] { self == .mp3 ? [44_100, 48_000] : commonRates }

        /// A half-second, 1 kHz, amplitude 0.5 mono sine in this format at `rate`.
        func file(rate: Double) throws -> URL {
            switch self {
            case .flac, .mp3:
                let ext = self == .flac ? "flac" : "mp3"
                return URL(fileURLWithPath: #filePath).deletingLastPathComponent()
                    .appendingPathComponent("Fixtures/sine-\(Int(rate)).\(ext)")
            default:
                return try write(rate: rate)
            }
        }

        private func write(rate: Double) throws -> URL {
            var settings: [String: Any] = [AVSampleRateKey: rate, AVNumberOfChannelsKey: 1]
            let ext: String
            switch self {
            case .wav24:
                ext = "wav"
                settings[AVFormatIDKey] = kAudioFormatLinearPCM
                settings[AVLinearPCMBitDepthKey] = 24
                settings[AVLinearPCMIsFloatKey] = false
            case .wavFloat, .cafFloat:
                ext = self == .wavFloat ? "wav" : "caf"
                settings[AVFormatIDKey] = kAudioFormatLinearPCM
                settings[AVLinearPCMBitDepthKey] = 32
                settings[AVLinearPCMIsFloatKey] = true
            case .aiff24:
                ext = "aif"
                settings[AVFormatIDKey] = kAudioFormatLinearPCM
                settings[AVLinearPCMBitDepthKey] = 24
                settings[AVLinearPCMIsFloatKey] = false
                settings[AVLinearPCMIsBigEndianKey] = true
            case .alac:
                ext = "m4a"
                settings[AVFormatIDKey] = kAudioFormatAppleLossless
                settings[AVEncoderBitDepthHintKey] = 24
            case .aac:
                ext = "m4a"
                settings[AVFormatIDKey] = kAudioFormatMPEG4AAC
                settings[AVEncoderBitRateKey] = 256_000
            case .flac, .mp3:
                fatalError("read from Fixtures")
            }
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("stem-\(UUID().uuidString).\(ext)")
            // A scope, so the file is closed (and an encoded one finished) before it is read.
            do {
                let file = try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
                let frames = Int(rate / 2)
                let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(frames))!
                buffer.frameLength = AVAudioFrameCount(frames)
                for n in 0..<frames { buffer.floatChannelData![0][n] = 0.5 * Float(sin(2 * .pi * 1000 * Double(n) / rate)) }
                try file.write(from: buffer)
            }
            return url
        }
    }

    /// Every format at every rate it can be, into every common output rate: half a second long, at the same level and
    /// pitch. Lossy formats get room for their encoder delay.
    @Test("Each format plays from each of its rates into each common rate", arguments: Format.allCases)
    func formatPlaysAtEveryRate(format: Format) throws {
        for fileRate in format.rates {
            let url: URL
            do {
                url = try format.file(rate: fileRate)
            } catch where format == .aac && fileRate > 48_000 {
                // The spec asks whether Apple's AAC encoder writes 88.2 and 96 kHz; if it can't, there is nothing to read.
                Issue.record("Apple's AAC encoder didn't write \(Int(fileRate)) Hz: \(error)")
                continue
            }
            for outputRate in commonRates {
                let samples = try AudioFileStemReaderTests.readAll(try AudioFileStemReader(url: url, outputSampleRate: outputRate))
                let label = "\(format.rawValue) \(Int(fileRate)) → \(Int(outputRate))"
                let lengthSlack = format.isLossy ? Int(outputRate * 0.05) : 2
                #expect(abs(samples.count - Int(outputRate / 2)) <= lengthSlack, "\(label): length \(samples.count)")
                guard samples.count > 100 else { continue }
                let middle = samples[samples.count / 4..<samples.count * 3 / 4]
                #expect(abs(AudioFileStemReaderTests.rms(middle) - 0.5 / 2.0.squareRoot()) < (format.isLossy ? 0.02 : 0.01),
                        "\(label): level")
                let expected = 2 * 1000 * Double(middle.count) / outputRate
                #expect(abs(Double(AudioFileStemReaderTests.zeroCrossings(middle)) - expected) <= (format.isLossy ? 4 : 2),
                        "\(label): pitch")
            }
        }
    }

    /// Lossless formats at their own rate come through sample for sample (within the bit depth).
    @Test("Lossless formats at their own rate come through untouched",
          arguments: [Format.wav24, .wavFloat, .aiff24, .cafFloat, .alac, .flac])
    func losslessUntouched(format: Format) throws {
        for rate in format.rates {
            let samples = try AudioFileStemReaderTests.readAll(try AudioFileStemReader(url: try format.file(rate: rate), outputSampleRate: rate))
            #expect(samples.count == Int(rate / 2), "\(format.rawValue) \(Int(rate)): length")
            let worst = samples.indices.map { n in abs(Double(samples[n]) - 0.5 * sin(2 * .pi * 1000 * Double(n) / rate)) }.max() ?? 1
            #expect(worst < 1e-4, "\(format.rawValue) \(Int(rate)): off by \(worst)")
        }
    }

    @Test("A stereo Apple Lossless Stem reads both sides, converted")
    func stereoALAC() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("stereo-\(UUID().uuidString).m4a")
        do {
            let file = try AVAudioFile(forWriting: url, settings: [AVFormatIDKey: kAudioFormatAppleLossless, AVSampleRateKey: 44_100,
                                                                  AVNumberOfChannelsKey: 2, AVEncoderBitDepthHintKey: 24],
                                       commonFormat: .pcmFormatFloat32, interleaved: false)
            let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 22_050)!
            buffer.frameLength = 22_050
            for n in 0..<22_050 {
                let v = 0.5 * Float(sin(2 * .pi * 1000 * Double(n) / 44_100))
                buffer.floatChannelData![0][n] = v
                buffer.floatChannelData![1][n] = -v
            }
            try file.write(from: buffer)
        }
        let reader = try AudioFileStemReader(url: url, outputSampleRate: 96_000)
        #expect(reader.channelCount == 2)
        let left = UnsafeMutablePointer<Float>.allocate(capacity: 4096), right = UnsafeMutablePointer<Float>.allocate(capacity: 4096)
        defer { left.deallocate(); right.deallocate() }
        let n = try reader.read(into: [left, right], frames: 4096)
        #expect(n > 1000)
        #expect((1000..<n).allSatisfy { abs(left[$0] + right[$0]) < 1e-3 }, "right is the left, inverted")
    }
}
#endif
