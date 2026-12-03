import AudioIO
import Testing

@testable import Playback

/// A Take whose Stems repeat `pattern` (one array per channel) for `frames` frames.
private func patternTake(_ stems: [(usb: [Int], pattern: [[Float]])], frames: Int = 4_800) -> PlaybackItem {
    PlaybackItem(
        stems: stems.map { stem in
            .init(usbChannels: stem.usb) { _ in
                ArrayStem(stem.pattern.map { channel in (0..<frames).map { channel[$0 % channel.count] } })
            }
        },
        sampleRate: 48_000, lengthFrames: frames)
}

private func controller(_ device: FakeAudioDevice) -> PlaybackController {
    PlaybackController(device: { device }, feeding: .manual)
}

@Suite("Output levels for the meters (#25)")
struct OutputLevelsTests {
    @Test("Known samples give a known peak and average level on the output they play to, and nothing elsewhere")
    func knownSamples() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 3)
        let player = controller(device)
        try player.load(patternTake([(usb: [2], pattern: [[0.5, -0.25, 0.25, -0.5]])]))
        player.play()
        _ = device.pull(frameCount: 8)
        let levels = player.snapshot().levels
        #expect(levels.count == 3, "one per output")
        #expect(levels[1] == OutputLevel(peak: 0.5, meanRectified: 0.375, frames: 8))
        #expect(levels[0] == OutputLevel(peak: 0, meanRectified: 0, frames: 0))
        #expect(levels[2] == OutputLevel(peak: 0, meanRectified: 0, frames: 0))
    }

    @Test("Each reading covers the time since the last one")
    func takenOnRead() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let player = controller(device)
        try player.load(patternTake([(usb: [1], pattern: [[1, -1]])]))
        player.play()
        _ = device.pull(frameCount: 4)
        #expect(player.snapshot().levels[0].peak == 1)
        #expect(player.snapshot().levels[0] == OutputLevel(peak: 0, meanRectified: 0, frames: 0), "read once")
    }

    @Test("Paused, the outputs measure silence")
    func pausedIsSilent() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = controller(device)
        try player.load(patternTake([(usb: [1], pattern: [[0.8]])]))
        _ = device.pull(frameCount: 16)
        #expect(player.snapshot().levels.allSatisfy { $0.peak == 0 && $0.meanRectified == 0 }, "loaded, not yet playing")
        player.play()
        _ = device.pull(frameCount: 16)
        #expect(player.snapshot().levels[0].peak == 0.8)
        player.pause()
        _ = device.pull(frameCount: 16)
        #expect(player.snapshot().levels.allSatisfy { $0.peak == 0 && $0.meanRectified == 0 }, "paused again")
    }

    @Test("A stereo pair's levels land on its two outputs, left then right")
    func stereoPair() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 4)
        let player = controller(device)
        try player.load(patternTake([(usb: [3, 4], pattern: [[0.5, -0.5], [0.25, -0.125]])]))
        player.play()
        _ = device.pull(frameCount: 8)
        let levels = player.snapshot().levels
        #expect(levels[2] == OutputLevel(peak: 0.5, meanRectified: 0.5, frames: 8))
        #expect(levels[3] == OutputLevel(peak: 0.25, meanRectified: 0.1875, frames: 8))
        #expect(levels[0].frames == 0 && levels[1].frames == 0)
    }

    @Test("The snapshot names the interface, its rate and its outputs, for the top of the screen")
    func interface() throws {
        let device = FakeAudioDevice(name: "X18/XR18", inputChannelCount: 0, outputChannelCount: 18, sampleRate: 48_000)
        let player = controller(device)
        #expect(player.snapshot().output == nil, "nothing loaded")
        try player.load(patternTake([(usb: [1], pattern: [[0.5]])]))
        #expect(player.snapshot().output == .init(name: "X18/XR18", sampleRate: 48_000, channelCount: 18))
    }

    @Test("Stopped, there are no levels")
    func stopped() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = controller(device)
        #expect(player.snapshot().levels.isEmpty)
    }
}
