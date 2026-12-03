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
    @Test("Mono Stems on any channel go to both sides, each at 1/√N")
    func knownSums() throws {
        let (_, device) = try playing([
            mono(1, [0.5, 0.25]), mono(5, [0.25, 0]), mono(9, [-0.5, 0.25]), mono(16, [0.25, 0.125]),
        ], outputs: 2)
        let out = device.pull(frameCount: 2)
        // (0.5 + 0.25 - 0.5 + 0.25) / 2 and (0.25 + 0 + 0.25 + 0.125) / 2
        #expect(out[0] == [0.25, 0.3125])
        #expect(out[1] == [0.25, 0.3125])
    }

    @Test("A stereo Stem keeps its left on the left and its right on the right")
    func stereoKeepsSides() throws {
        let (_, device) = try playing([
            mono(3, [0.5, 0.25]), mono(4, [0, 0]), mono(7, [0, 0]),
            PlaybackStem(usbChannels: [5, 6], reader: ArrayStem([[0.25, 0], [-0.25, 0.5]])),
        ], outputs: 2)
        let out = device.pull(frameCount: 2)
        // Four Stems, each at 1/2.
        #expect(out[0] == [0.375, 0.125])
        #expect(out[1] == [0.125, 0.375])
    }

    @Test("N full-scale Stems in phase never pass full scale", arguments: [1, 2, 3, 7, 16, 32])
    func headroom(stemCount: Int) throws {
        for (outputs, fullScale) in [(2, Float(1)), (2, Float(-1)), (1, Float(1))] {
            var stems = (0..<stemCount - 1).map { mono(3 + $0, Array(repeating: fullScale, count: 4096)) }
            stems.append(PlaybackStem(usbChannels: [40, 41], reader: ArrayStem([Array(repeating: fullScale, count: 4096),
                                                                               Array(repeating: fullScale, count: 4096)])))
            let (_, device) = try playing(stems, outputs: outputs)
            let out = device.pull(frameCount: 4096)
            for side in out {
                #expect(side.allSatisfy { abs($0) <= 1 }, "\(stemCount) Stems, \(outputs) outputs")
            }
        }
    }

    @Test("A loud moment is held at the limiter's ceiling, −0.3 dBFS, and recovers after")
    func limiter() throws {
        // 16 Stems at half scale in phase sum to 8 × 1/4 = 2: twice full scale. Then a quiet tail.
        let loud = Array(repeating: Float(0.5), count: 100) + Array(repeating: Float(0.01), count: 20_000)
        let (_, device) = try playing((1...16).map { mono($0, loud) }, outputs: 2)
        let out = device.pull(frameCount: 20_100)
        let ceiling = PlaybackSession.previewLimitThreshold
        for side in out {
            #expect(side.prefix(100).allSatisfy { $0 <= ceiling && $0 > ceiling * 0.999 }, "held at the ceiling")
            #expect(abs(side.last! - 0.04) < 0.0001, "released back to unity gain: 16 × 0.01 / 4")
        }
    }

    @Test("Typical uncorrelated Stems play √N times louder than 1/N would: 4×, 12 dB, for 16")
    func louder() throws {
        // 16 Stems of deterministic noise at ±0.05 (a fixed LCG per Stem): their sum stays well under the ceiling.
        var seed: UInt32 = 1
        func noise(_ n: Int) -> [Float] {
            (0..<n).map { _ in seed = seed &* 1_664_525 &+ 1_013_904_223; return (Float(seed >> 8) / Float(1 << 24) - 0.5) * 0.1 }
        }
        let samples = (1...16).map { _ in noise(4096) }
        let (_, device) = try playing(samples.enumerated().map { mono($0.offset + 1, $0.element) }, outputs: 2)
        let out = device.pull(frameCount: 4096)
        let sum = (0..<4096).map { i in samples.reduce(Float(0)) { $0 + $1[i] } }
        func rms(_ x: [Float]) -> Float { (x.reduce(Float(0)) { $0 + $1 * $1 } / Float(x.count)).squareRoot() }
        let oldLaw = rms(sum) / 16
        #expect(out[0].allSatisfy { abs($0) < PlaybackSession.previewLimitThreshold }, "never limited")
        #expect(abs(rms(out[0]) / oldLaw - 4) < 0.01)
    }

    @Test("A single quiet Stem passes untouched: no gain, no limiting")
    func quietUntouched() throws {
        let samples: [Float] = [0.1, -0.2, 0.3, -0.05, 0]
        let (_, device) = try playing([mono(5, samples)], outputs: 2)
        let out = device.pull(frameCount: 5)
        #expect(out[0] == samples && out[1] == samples)
    }

    @Test("A jump in the preview lands on the exact frame, and the position follows")
    func jump() throws {
        // Four identical ramps at n/65536, so the mix at frame n is exactly 4 × n/65536 × 1/2 = n/32768.
        let ramp = (0..<5000).map { Float($0) / 65536 }
        let (session, device) = try playing((3...6).map { mono($0, ramp) }, outputs: 2)
        #expect(device.pull(frameCount: 2)[0] == [0, Float(1) / 32768])
        try session.seek(toFrame: 2000)
        _ = device.pull(frameCount: 1)
        try session.fill()
        let out = device.pull(frameCount: 3)
        let expected: [Float] = [2000, 2001, 2002].map { $0 / 32768 }
        #expect(out[0] == expected && out[1] == expected)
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

/// 2^-20: keeps the controller's ramps far under the limiter's ceiling, and exact in Float.
private let unit: Float = 1.0 / 1_048_576

/// Sixteen mono Stems on USB 1–16 at 48 kHz; Stem k's sample n is (k + n) × 2^-20.
private func sixteenStems(frames: Int, markers: [Int] = []) -> PlaybackItem {
    PlaybackItem(stems: (1...16).map { k in .init(usbChannels: [k]) { _ in ArrayStem([(0..<frames).map { Float(k + $0) * unit }]) } },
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
        // (136 + 16n) × 2^-20 × 1/4 = (34 + 4n) × 2^-20
        let out = device.pull(frameCount: 2)
        let expected = [96_034 * unit, 96_038 * unit]
        #expect(out[0] == expected && out[1] == expected)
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
        #expect(device.pull(frameCount: 2)[1] == [12 * unit, 13 * unit])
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
        #expect(out[2] == [3 * unit, 4 * unit] && out[15] == [16 * unit, 17 * unit] && out[16] == [0, 0])
    }
}
