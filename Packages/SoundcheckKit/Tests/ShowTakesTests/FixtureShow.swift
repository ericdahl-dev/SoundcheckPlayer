import BroadcastWave
import Destinations
import Foundation
import TakeFile

/// A small ShowRecorder Show written in a temp folder, the way ShowRecorder writes one: a Take folder per Take with its
/// Take.json and 24-bit Broadcast WAV Stems. Each Stem holds one level per channel, a multiple of 1/16 so it reads back
/// exactly, and Gaps hold silence, as ShowRecorder leaves them until they're Repaired.
struct FixtureShow {
    struct Stem {
        var usbChannel: Int
        /// One level per channel: one for mono, two (left, right) for a stereo pair.
        var levels: [Float]
    }

    static let name = "2026-12-02 Soundcheck"
    static let rate = 48_000

    /// A fresh, empty folder for the operator to have picked.
    static func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "ShowTakes-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Writes Take `take` of the Show into `shows` (a folder of Show folders): `frames` long, silent over `silent`.
    @discardableResult
    static func writeTake(in shows: URL, take: Int = 1, stems: [Stem], frames: Int = 4_800, silent: [Range<Int>] = [],
                          gaps: [TakeMetadata.Gap] = [], repairs: [TakeMetadata.Repair] = []) throws -> URL {
        let folder = shows.appending(path: name, directoryHint: .isDirectory).appending(path: TakeMetadata.name(take: take), directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var channels: [TakeMetadata.USBChannel] = []
        for stem in stems {
            let file = String(format: "%02d Source %d.wav", stem.usbChannel, stem.usbChannel)
            var entry = TakeMetadata.USBChannel(usbChannel: stem.usbChannel, stemFile: file, name: "Source \(stem.usbChannel)",
                                                hasMixerName: false, color: .init(hue: "white", inverted: false))
            if stem.levels.count == 2 { entry.channels = 2 }
            channels.append(entry)
            let writer = try StemWriter(url: folder.appending(path: file), info: .init(
                sampleRate: rate, description: entry.name, originator: "ShowRecorder", timeReference: 0,
                originationDate: Date(timeIntervalSince1970: 0), channels: stem.levels.count))
            let samples: [Float] = (0..<frames).flatMap { frame in
                silent.contains { $0.contains(frame) } ? stem.levels.map { _ in 0 } : stem.levels
            }
            try samples.withUnsafeBufferPointer { try writer.append($0) }
            try writer.finalize()
        }
        var metadata = TakeMetadata(show: name, take: take, startedAt: Date(timeIntervalSince1970: 0), sampleRate: rate,
                                    timeReference: 0, usbChannels: channels)
        metadata.gaps = gaps
        metadata.repairs = repairs
        try metadata.write(to: folder)
        return folder
    }
}
