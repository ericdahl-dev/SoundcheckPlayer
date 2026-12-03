#if canImport(Meters)
import AudioIO
import Foundation
import Meters
import Testing

@testable import Playback

/// The player screen's meters once paused (#81): the controller's levels go to silence, and ShowKit's ballistics take
/// the meter to rest within the usual decay. Polled as the screen polls, 30 times a second, with the fake device pulled
/// in between as an interface would.
@Suite("Paused, the meters fall to rest (#81)")
struct PausedMetersTests {
    /// The screen's poll, about 33 ms.
    static let poll = 1.0 / 30
    /// Long enough for the slowest part of the ballistics: the peak bar falling from full scale at 20 dB a second to
    /// the -80 dBFS floor, about 4 s.
    static let restSeconds = 4.5

    private static func loudTake(usb: [Int], frames: Int = 48_000 * 30) -> PlaybackItem {
        PlaybackItem(stems: usb.map { channel in
            .init(usbChannels: [channel]) { _ in ArrayStem([(0..<frames).map { $0 % 2 == 0 ? Float(0.9) : -0.9 }]) }
        }, sampleRate: 48_000, lengthFrames: frames)
    }

    /// One poll: the interface pulls what plays in 33 ms, the screen reads the snapshot and updates its meters, as
    /// `Player.refresh` does with `MeterModel` (output levels, or in the preview mix each Stem's own).
    private static func poll(_ player: PlaybackController, _ device: FakeAudioDevice, _ meters: inout [ChannelMeter]) {
        _ = device.pull(frameCount: 1_600)
        player.feed()
        let now = player.snapshot()
        let source = now.previewMixing ? now.stemLevels : now.levels
        for lane in meters.indices {
            let level = source.indices.contains(lane) ? source[lane] : OutputLevel(peak: 0, meanRectified: 0, frames: 0)
            meters[lane].update(ChannelLevel(peak: level.peak, meanRectified: level.meanRectified, frames: level.frames), seconds: poll)
        }
    }

    private static func atRest(_ meter: ChannelMeter) -> Bool {
        meter.averageDbfs <= VUMeter.floorDbfs && meter.peakDbfs <= VUMeter.floorDbfs
            && (meter.peakBar <= 0 || 20 * log10(Double(meter.peakBar)) <= VUMeter.floorDbfs)
    }

    private static func pollUntilRest(_ player: PlaybackController, _ device: FakeAudioDevice,
                                      _ meters: inout [ChannelMeter]) -> Int? {
        for count in 1...Int(restSeconds / poll) {
            poll(player, device, &meters)
            if meters.allSatisfy(atRest) { return count }
        }
        return nil
    }

    @Test("Each output on its own channel: loud, then paused, the meters reach rest within the decay and stay there")
    func outputs() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 4)
        let player = PlaybackController(device: { device }, feeding: .manual)
        try player.load(Self.loudTake(usb: [1, 2]))
        var meters = Array(repeating: ChannelMeter(), count: 4)
        player.play()
        for _ in 0..<15 { Self.poll(player, device, &meters) }
        #expect(!Self.atRest(meters[0]), "playing, the meter is up")
        player.pause()
        let polls = Self.pollUntilRest(player, device, &meters)
        #expect(polls != nil, "at rest within \(Self.restSeconds) s of pausing")
        for _ in 0..<30 { Self.poll(player, device, &meters) }
        #expect(meters.allSatisfy(Self.atRest), "and stays there")
    }

    @Test("The preview mix: paused and at rest, a skip forward or back (#68, #75) leaves the meters at rest")
    func previewMixSkip() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = PlaybackController(device: { device }, feeding: .manual)
        try player.load(Self.loudTake(usb: [1, 3, 5]))
        var meters = Array(repeating: ChannelMeter(), count: 5)
        player.play()
        for _ in 0..<15 { Self.poll(player, device, &meters) }
        #expect(player.snapshot().previewMixing, "three Stems past two outputs: the preview mix")
        #expect(!Self.atRest(meters[4]), "playing, Stem 5's meter is up")
        player.pause()
        #expect(Self.pollUntilRest(player, device, &meters) != nil, "at rest within \(Self.restSeconds) s")
        player.skip(seconds: 10)
        for _ in 0..<3 { Self.poll(player, device, &meters) }
        #expect(meters.allSatisfy(Self.atRest), "still at rest after +10 s")
        player.skip(seconds: -10)
        for _ in 0..<3 { Self.poll(player, device, &meters) }
        #expect(meters.allSatisfy(Self.atRest), "still at rest after -10 s")
    }
}
#endif
