import AudioIO
import Testing

@testable import Playback

/// A Take whose Stems repeat `pattern` (one array per channel) for `frames` frames.
private func patternTake(_ stems: [(usb: [Int], pattern: [[Float]])], frames: Int = 48_000) -> PlaybackItem {
    PlaybackItem(
        stems: stems.map { stem in
            .init(usbChannels: stem.usb) { _ in
                ArrayStem(stem.pattern.map { channel in (0..<frames).map { channel[$0 % channel.count] } })
            }
        },
        sampleRate: 48_000, lengthFrames: frames)
}

private let silent = OutputLevel(peak: 0, meanRectified: 0, frames: 0)

@Suite("Each Stem's own level in the preview mix (#65)")
struct StemLevelsTests {
    @Test("Known samples give each Stem's channel its own peak and average, before the mix; empty channels get nothing")
    func knownSamples() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = PlaybackController(device: { device }, feeding: .manual)
        try player.load(patternTake([
            (usb: [1], pattern: [[0.5, -0.25]]),
            (usb: [3, 4], pattern: [[0.25], [-0.125, 0.125]]),
            (usb: [6], pattern: [[0.75, 0.25]]),
        ]))
        player.play()
        _ = device.pull(frameCount: 8)
        let levels = player.snapshot().stemLevels
        try #require(levels.count == 6, "one per channel, up to the last with a Stem")
        #expect(levels[0] == OutputLevel(peak: 0.5, meanRectified: 0.375, frames: 8))
        #expect(levels[1] == silent, "no Stem on channel 2")
        #expect(levels[2] == OutputLevel(peak: 0.25, meanRectified: 0.25, frames: 8))
        #expect(levels[3] == OutputLevel(peak: 0.125, meanRectified: 0.125, frames: 8))
        #expect(levels[4] == silent)
        #expect(levels[5] == OutputLevel(peak: 0.75, meanRectified: 0.5, frames: 8), "past the 2 outputs, still measured")
    }

    @Test("Levels follow what has played, not what was read ahead: nothing before the outputs pull, then each read covers the time since the last")
    func asHeard() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = PlaybackController(device: { device }, feeding: .manual)
        // Loud for the first two blocks (levels are kept per 512 frames), then quiet: the read-ahead has both already.
        let frames = 48_000
        let loud = 2 * StemMeters.blockFrames
        let samples = (0..<frames).map { $0 < loud ? Float(0.75) : Float(0.125) }
        try player.load(PlaybackItem(stems: [.init(usbChannels: [5]) { _ in ArrayStem([samples]) }],
                                     sampleRate: 48_000, lengthFrames: frames))
        player.play()
        let before = player.snapshot().stemLevels
        try #require(before.count == 5)
        #expect(before[4] == silent, "read ahead, not yet heard")
        _ = device.pull(frameCount: loud)
        #expect(player.snapshot().stemLevels[4] == OutputLevel(peak: 0.75, meanRectified: 0.75, frames: loud))
        _ = device.pull(frameCount: 2_000)
        #expect(player.snapshot().stemLevels[4] == OutputLevel(peak: 0.125, meanRectified: 0.125, frames: 2_000))
        player.pause()
        _ = device.pull(frameCount: 2_000)
        #expect(player.snapshot().stemLevels[4] == silent, "paused, nothing plays")
    }

    @Test("A known signal on Stem 5 moves lane 5 and leaves lane 1, an active Stem playing silence, at zero; never the summed outputs")
    func ownStemNotTheSum() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = PlaybackController(device: { device }, feeding: .manual)
        try player.load(patternTake([(usb: [1], pattern: [[0]]), (usb: [5], pattern: [[0.5, -0.5]])]))
        player.play()
        let out = device.pull(frameCount: 64)
        #expect(out[0].contains { $0 != 0 }, "the sum on output 1 carries Stem 5")
        let levels = player.snapshot().stemLevels
        try #require(levels.count == 5)
        #expect(levels[4] == OutputLevel(peak: 0.5, meanRectified: 0.5, frames: 64), "lane 5 moves")
        #expect(levels[0].peak == 0 && levels[0].meanRectified == 0, "lane 1 stays at zero, though output 1 plays the mix")
    }

    @Test("Paused, a jump or a skip (#68, #75) brings no levels: the meters stay at rest, and after Play each read covers only what played since the jump (#81)")
    func pausedJumpIsSilent() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = PlaybackController(device: { device }, feeding: .manual)
        try player.load(patternTake([(usb: [5], pattern: [[0.5, -0.5]])]))
        player.play()
        _ = device.pull(frameCount: 1_024)
        #expect(player.snapshot().stemLevels[4].peak == 0.5)
        player.pause()
        _ = device.pull(frameCount: 512)
        #expect(player.snapshot().stemLevels[4] == silent, "paused")
        player.jump(toFrame: 24_000)
        _ = device.pull(frameCount: 512)
        for read in 1...3 {
            #expect(player.snapshot().stemLevels[4] == silent, "paused after a jump forward, read \(read)")
        }
        player.jump(toFrame: 2_000)
        _ = device.pull(frameCount: 512)
        #expect(player.snapshot().stemLevels[4] == silent, "paused after a jump back")
        player.feed()
        player.play()
        _ = device.pull(frameCount: 1_024)
        #expect(player.snapshot().stemLevels[4] == OutputLevel(peak: 0.5, meanRectified: 0.5, frames: 1_024),
                "only the frames played since the jump, counted once")
    }

    @Test("With the preview off, each Stem plays on its own output and there are no Stem levels")
    func previewOff() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 18)
        let player = PlaybackController(device: { device }, feeding: .manual)
        try player.load(patternTake([(usb: [3], pattern: [[0.5]])]))
        player.play()
        _ = device.pull(frameCount: 8)
        #expect(player.snapshot().stemLevels.isEmpty)
    }
}
