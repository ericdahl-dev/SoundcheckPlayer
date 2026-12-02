#if canImport(AVFAudio)
import AVFAudio
import Foundation
import Testing

@testable import Playback

/// A Take recorded at one rate plays into a mixer at another (Eric, 2026-12-02: a show recorded at 44.1 kHz, a gig
/// mixer at 96 kHz). These read real WAV files through AVAudioConverter, so they run on macOS only.
/// The rates shows are most often recorded and mixed at (Eric, 2026-12-02).
let commonRates: [Double] = [44_100, 48_000, 88_200, 96_000]

@Suite("Stem reader sample rates")
struct AudioFileStemReaderTests {
    /// Writes a mono 32-bit float WAV of `seconds` of a `hz` sine at amplitude 0.5, and returns its URL.
    static func sineFile(rate: Double, hz: Double = 1000, seconds: Double = 1) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("sine-\(UUID().uuidString).wav")
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate, AVNumberOfChannelsKey: 1,
                                       AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true]
        let file = try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
        let frames = Int(rate * seconds)
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(frames))!
        buffer.frameLength = AVAudioFrameCount(frames)
        for n in 0..<frames { buffer.floatChannelData![0][n] = 0.5 * Float(sin(2 * .pi * hz * Double(n) / rate)) }
        try file.write(from: buffer)
        return url
    }

    /// Everything the reader gives, `chunk` frames at a time.
    static func readAll(_ reader: AudioFileStemReader, chunk: Int = PlaybackSession.chunkFrames) throws -> [Float] {
        let out = UnsafeMutablePointer<Float>.allocate(capacity: chunk)
        defer { out.deallocate() }
        var all: [Float] = []
        while true {
            let n = try reader.read(into: [out], frames: chunk)
            if n == 0 { return all }
            all.append(contentsOf: UnsafeBufferPointer(start: out, count: n))
        }
    }

    static func rms(_ samples: ArraySlice<Float>) -> Double {
        (samples.reduce(0) { $0 + Double($1 * $1) } / Double(max(samples.count, 1))).squareRoot()
    }

    static func zeroCrossings(_ samples: ArraySlice<Float>) -> Int {
        zip(samples, samples.dropFirst()).filter { ($0 < 0) != ($1 < 0) }.count
    }

    @Test("At the file's own rate the samples come through untouched", arguments: commonRates)
    func sameRate(rate: Double) throws {
        let url = try Self.sineFile(rate: rate, seconds: 0.25)
        let samples = try Self.readAll(try AudioFileStemReader(url: url, outputSampleRate: rate))
        #expect(samples.count == Int(rate / 4))
        #expect(abs(samples[12] - 0.5 * Float(sin(2 * .pi * 1000 * 12 / rate))) < 1e-6)
    }

    @Test("A Take at any common rate plays at any other: same length in seconds, same pitch, same level",
          arguments: commonRates.flatMap { from in commonRates.filter { $0 != from }.map { (from, $0) } })
    func converts(rates: (Double, Double)) throws {
        let (fileRate, outputRate) = rates
        let url = try Self.sineFile(rate: fileRate)
        let samples = try Self.readAll(try AudioFileStemReader(url: url, outputSampleRate: outputRate))
        #expect(abs(samples.count - Int(outputRate)) <= 2, "one second at the output rate")
        let middle = samples[samples.count / 4..<samples.count * 3 / 4]  // away from the edges' filter ramps
        #expect(abs(Self.rms(middle) - 0.5 / 2.0.squareRoot()) < 0.01, "level kept")
        let expected = 2 * 1000 * Double(middle.count) / outputRate
        #expect(abs(Double(Self.zeroCrossings(middle)) - expected) <= 2, "pitch kept: a 1 kHz tone stays 1 kHz")
    }

    @Test("Small reads hand out every converted frame, in order, none lost")
    func smallReads() throws {
        let url = try Self.sineFile(rate: 44_100, seconds: 0.5)
        let whole = try Self.readAll(try AudioFileStemReader(url: url, outputSampleRate: 96_000))
        let bits = try Self.readAll(try AudioFileStemReader(url: url, outputSampleRate: 96_000), chunk: 1000)
        #expect(bits.count == whole.count)
        #expect(zip(bits, whole).allSatisfy { abs($0 - $1) < 1e-5 })
    }

    @Test("A jump counts in output frames and lands on the matching point of the recording")
    func seekConverted() throws {
        let url = try Self.sineFile(rate: 44_100)
        let reader = try AudioFileStemReader(url: url, outputSampleRate: 96_000)
        _ = try Self.readAll(reader)
        try reader.seek(toFrame: 48_000)  // half a second at 96 kHz
        let rest = try Self.readAll(reader)
        #expect(abs(rest.count - 48_000) <= 2)
        // The tone goes on in phase from half a second: compare with the sine itself, past the filter's settling.
        let check = 2_000..<2_100
        let error = check.map { n in abs(Double(rest[n]) - 0.5 * sin(2 * .pi * 1000 * Double(48_000 + n) / 96_000)) }.max()!
        #expect(error < 0.02)
    }
}
#endif
