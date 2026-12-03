import AudioIO
import Testing

@testable import Playback

/// A session on a fake device, filled and playing.
private func playing(_ stems: [PlaybackStem], outputs: Int, preview: Bool = true) throws -> (PlaybackSession, FakeAudioDevice) {
    let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: outputs)
    let session = PlaybackSession(stems: stems, outputChannelCount: outputs, previewMix: preview)
    try session.fill()
    try device.start(output: session.makeOutputHandler())
    session.play()
    return (session, device)
}

private func mono(_ usb: Int, _ samples: [Float]) -> PlaybackStem {
    PlaybackStem(usbChannels: [usb], reader: ArrayStem([samples]))
}

@Suite("Stereo prep preview (#39)")
struct PreviewMixTests {
    @Test("Mono Stems on any channel go to both sides, each at 1/N")
    func knownSums() throws {
        let (_, device) = try playing([
            mono(1, [0.5, 1]), mono(5, [0.25, 0]), mono(9, [-0.5, 1]), mono(16, [1, 0.5]),
        ], outputs: 2)
        let out = device.pull(frameCount: 2)
        // (0.5 + 0.25 - 0.5 + 1) / 4 and (1 + 0 + 1 + 0.5) / 4
        #expect(out[0] == [0.3125, 0.625])
        #expect(out[1] == [0.3125, 0.625])
    }

    @Test("A stereo Stem keeps its left on the left and its right on the right")
    func stereoKeepsSides() throws {
        let (_, device) = try playing([
            mono(3, [1, 0.5]),
            PlaybackStem(usbChannels: [5, 6], reader: ArrayStem([[0.5, 0], [-0.5, 1]])),
        ], outputs: 2)
        let out = device.pull(frameCount: 2)
        #expect(out[0] == [0.75, 0.25])
        #expect(out[1] == [0.25, 0.75])
    }

    @Test("N full-scale Stems summed never pass full scale", arguments: [1, 2, 3, 7, 16, 32])
    func headroom(stemCount: Int) throws {
        for (outputs, fullScale) in [(2, Float(1)), (2, Float(-1)), (1, Float(1))] {
            var stems = (0..<stemCount - 1).map { mono(3 + $0, [fullScale, fullScale]) }
            stems.append(PlaybackStem(usbChannels: [40, 41], reader: ArrayStem([[fullScale, fullScale], [fullScale, fullScale]])))
            let (_, device) = try playing(stems, outputs: outputs)
            let out = device.pull(frameCount: 2)
            for side in out {
                for sample in side { #expect(abs(sample) <= 1 && abs(sample) > 0.99, "\(stemCount) Stems, \(outputs) outputs") }
            }
        }
    }

    @Test("A jump in the preview lands on the exact frame, and the position follows")
    func jump() throws {
        let (session, device) = try playing([
            PlaybackStem(usbChannels: [3], reader: ArrayStem(base: 0, frames: 5000)),
            PlaybackStem(usbChannels: [4], reader: ArrayStem(base: 1000, frames: 5000)),
        ], outputs: 2)
        #expect(device.pull(frameCount: 2)[0] == [500, 501])
        try session.seek(toFrame: 2000)
        _ = device.pull(frameCount: 1)
        try session.fill()
        let out = device.pull(frameCount: 3)
        #expect(out[0] == [2500, 2501, 2502] && out[1] == [2500, 2501, 2502])
        #expect(session.playedFrames == 2003)
    }

    @Test("In the preview no channel counts as unplayable")
    func nothingUnplayable() {
        let session = PlaybackSession(stems: [mono(7, [1])], outputChannelCount: 2, previewMix: true)
        #expect(session.unplayableUSBChannels.isEmpty && session.isPreviewMix)
    }

    @Test("Offered on 2 outputs or fewer when Stems use more channels; never with the mixer's outputs")
    func offered() {
        #expect(PlaybackController.offersPreview(outputs: 2, usedChannels: Array(1...16)))
        #expect(PlaybackController.offersPreview(outputs: 1, usedChannels: [1, 2]))
        #expect(!PlaybackController.offersPreview(outputs: 2, usedChannels: [1, 2]))
        #expect(!PlaybackController.offersPreview(outputs: 3, usedChannels: Array(1...16)))
        #expect(!PlaybackController.offersPreview(outputs: 18, usedChannels: Array(1...16)))
    }

    @Test("The status line says it's a prep preview, not the soundcheck")
    func status() {
        #expect(PlaybackStatus.text(outputs: 2, outputRate: 44_100, sourceRates: [48_000], usedChannels: Array(1...16),
                                    unplayableChannels: [], previewMix: true)
                == "2 outputs at 44.1 kHz. Converting from 48 kHz. Preview: every Stem mixed to stereo, for prep only. Connect the mixer to soundcheck.")
        #expect(PlaybackStatus.text(outputs: 1, outputRate: 48_000, sourceRates: [48_000], usedChannels: [1, 2, 3],
                                    unplayableChannels: [], previewMix: true)
                == "1 output at 48 kHz. Preview: every Stem mixed to mono, for prep only. Connect the mixer to soundcheck.")
    }
}

/// Sixteen mono Stems on USB 1–16 at 48 kHz; Stem k's sample n is 1000k + n.
private func sixteenStems(frames: Int, markers: [Int] = []) -> PlaybackItem {
    PlaybackItem(stems: (1...16).map { k in .init(usbChannels: [k]) { _ in ArrayStem(base: Float(1000 * k), frames: frames) } },
                 sampleRate: 48_000, lengthFrames: frames, markers: markers, sourceRates: [48_000])
}

@Suite("Stereo prep preview in the controller (#39)")
struct PreviewControllerTests {
    @Test("On a phone's 2 outputs the preview is offered and plays every Stem; a Marker jump lands on its sample")
    func phone() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = PlaybackController(device: { device }, feeding: .manual)
        try player.load(sixteenStems(frames: 48_000, markers: [24_000]))
        let now = player.snapshot()
        #expect(now.previewOffered && now.previewMixing)
        #expect(now.status == "2 outputs at 48 kHz. Preview: every Stem mixed to stereo, for prep only. Connect the mixer to soundcheck.")
        player.nextMarker()
        player.feed()
        _ = device.pull(frameCount: 1)
        player.feed()
        #expect(player.snapshot().position == 24_000)
        player.play()
        // (1000 + 2000 + … + 16000) / 16 + n = 8500 + n
        let out = device.pull(frameCount: 2)
        #expect(out[0] == [32_500, 32_501] && out[1] == [32_500, 32_501])
        #expect(player.snapshot().position == 24_002)
    }

    @Test("Turned off, each Stem plays on its own channel again, from the same place")
    func turnOff() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = PlaybackController(device: { device }, feeding: .manual)
        try player.load(sixteenStems(frames: 48_000))
        player.play()
        _ = device.pull(frameCount: 10)
        player.setPreview(false)
        player.feed()
        _ = device.pull(frameCount: 1)
        player.feed()
        let now = player.snapshot()
        #expect(now.previewOffered && !now.previewMixing && now.state == .playing && now.position == 10)
        #expect(now.status?.contains("Only channels 1–2 play here.") == true)
        #expect(device.pull(frameCount: 2)[1] == [2010, 2011])
    }

    @Test("With the mixer's outputs the preview isn't offered: every Stem on its own channel")
    func mixer() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 18)
        let player = PlaybackController(device: { device }, feeding: .manual)
        try player.load(sixteenStems(frames: 48_000))
        let now = player.snapshot()
        #expect(!now.previewOffered && !now.previewMixing)
        player.play()
        let out = device.pull(frameCount: 2)
        #expect(out[2] == [3000, 3001] && out[15] == [16_000, 16_001] && out[16] == [0, 0])
    }
}
