import AudioIO
import Testing

@testable import Playback

/// A Stem held in memory: channel `c`'s samples, read in order.
final class ArrayStem: StemReading {
    let samples: [[Float]]
    var position = 0
    var channelCount: Int { samples.count }

    init(_ samples: [[Float]]) { self.samples = samples }

    /// A mono Stem whose sample n is `base + n`, so every sample says where it came from.
    convenience init(base: Float, frames: Int) { self.init([(0..<frames).map { base + Float($0) }]) }

    func read(into channels: [UnsafeMutablePointer<Float>], frames: Int) throws -> Int {
        let n = min(frames, samples[0].count - position)
        guard n > 0 else { return 0 }
        for (c, out) in channels.enumerated() where c < samples.count {
            samples[c].withUnsafeBufferPointer { out.update(from: $0.baseAddress! + position, count: n) }
        }
        position += n
        return n
    }

    func seek(toFrame frame: Int) throws { position = min(max(frame, 0), samples[0].count) }
}

@Suite("Playback session")
struct PlaybackSessionTests {
    @Test("Each Stem plays on the output of its USB Channel; outputs with no Stem stay silent")
    func stemsReachTheirOutputs() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 4)
        let session = PlaybackSession(stems: [
            PlaybackStem(usbChannels: [1], reader: ArrayStem(base: 1000, frames: 100)),
            PlaybackStem(usbChannels: [3], reader: ArrayStem(base: 3000, frames: 100)),
        ], outputChannelCount: 4)
        try session.fill()
        try device.start(output: session.makeOutputHandler())
        session.play()

        let out = device.pull(frameCount: 4)
        #expect(out[0] == [1000, 1001, 1002, 1003])
        #expect(out[1] == [0, 0, 0, 0])
        #expect(out[2] == [3000, 3001, 3002, 3003])
        #expect(out[3] == [0, 0, 0, 0])
    }

    @Test("A stereo Stem plays its left channel on its first USB Channel and its right on the next")
    func stereoPair() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let session = PlaybackSession(stems: [PlaybackStem(usbChannels: [1, 2], reader: ArrayStem([[1, 2, 3], [-1, -2, -3]]))],
                                      outputChannelCount: 2)
        try session.fill()
        try device.start(output: session.makeOutputHandler())
        session.play()
        let out = device.pull(frameCount: 3)
        #expect(out[0] == [1, 2, 3] && out[1] == [-1, -2, -3])
    }

    @Test("Pause plays silence and keeps the place: resuming goes on from the very next frame, none lost or repeated")
    func pauseAndResume() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let session = PlaybackSession(stems: [PlaybackStem(usbChannels: [1], reader: ArrayStem(base: 0, frames: 1000))],
                                      outputChannelCount: 1)
        try session.fill()
        try device.start(output: session.makeOutputHandler())

        #expect(device.pull(frameCount: 3)[0] == [0, 0, 0], "starts paused")
        session.play()
        #expect(device.pull(frameCount: 3)[0] == [0, 1, 2])
        session.pause()
        #expect(device.pull(frameCount: 3)[0] == [0, 0, 0])
        #expect(session.playedFrames == 3)
        session.play()
        #expect(device.pull(frameCount: 3)[0] == [3, 4, 5])
        #expect(session.playedFrames == 6)
    }

    @Test("Stems of different lengths stay in step: a shorter one is padded with silence")
    func differentLengths() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let session = PlaybackSession(stems: [
            PlaybackStem(usbChannels: [1], reader: ArrayStem(base: 10, frames: 6)),
            PlaybackStem(usbChannels: [2], reader: ArrayStem(base: 50, frames: 3)),
        ], outputChannelCount: 2)
        try session.fill()
        #expect(session.fedFrames == 6)
        try device.start(output: session.makeOutputHandler())
        session.play()
        let out = device.pull(frameCount: 6)
        #expect(out[0] == [10, 11, 12, 13, 14, 15])
        #expect(out[1] == [50, 51, 52, 0, 0, 0])
        #expect(session.isFinished)
    }

    @Test("Reading ahead stops when the rings are full and goes on as they play, in step, until every Stem ends")
    func readsAheadInChunks() throws {
        let frames = PlaybackSession.ringFrames + 3 * PlaybackSession.chunkFrames
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let session = PlaybackSession(stems: [
            PlaybackStem(usbChannels: [1], reader: ArrayStem(base: 0, frames: frames)),
            PlaybackStem(usbChannels: [2], reader: ArrayStem(base: 0, frames: frames)),
        ], outputChannelCount: 2)
        try session.fill()
        #expect(session.fedFrames == PlaybackSession.ringFrames, "full rings stop the read-ahead")
        try device.start(output: session.makeOutputHandler())
        session.play()
        var checked = 0
        while !session.isFinished {
            try session.fill()
            let out = device.pull(frameCount: 1024)
            let n = min(1024, frames - checked)
            #expect(Array(out[0].prefix(n)) == (checked..<checked + n).map(Float.init))
            #expect(out[0] == out[1], "both outputs in step")
            checked += 1024
            if checked > frames + 4096 { break }
        }
        #expect(session.isFinished && session.fedFrames == frames)
    }

    @Test("A jump while playing goes on from the exact frame jumped to, and the position follows the frames played")
    func jumpWhilePlaying() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let session = PlaybackSession(stems: [PlaybackStem(usbChannels: [1], reader: ArrayStem(base: 0, frames: 5000))],
                                      outputChannelCount: 1)
        try session.fill()
        try device.start(output: session.makeOutputHandler())
        session.play()
        #expect(device.pull(frameCount: 4)[0] == [0, 1, 2, 3])

        try session.seek(toFrame: 1000)
        #expect(session.playedFrames == 1000)
        #expect(try session.fill() == 0, "nothing new is read until the audio thread drops what's waiting")
        #expect(device.pull(frameCount: 4)[0] == [0, 0, 0, 0], "nothing from before the jump plays after it")
        #expect(session.playedFrames == 1000, "silence while the read-ahead catches up doesn't move the position")
        try session.fill()
        #expect(device.pull(frameCount: 4)[0] == [1000, 1001, 1002, 1003])
        #expect(session.playedFrames == 1004)
    }

    @Test("A jump while paused plays from that frame on Play")
    func jumpWhilePaused() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let session = PlaybackSession(stems: [PlaybackStem(usbChannels: [1], reader: ArrayStem(base: 0, frames: 100))],
                                      outputChannelCount: 1)
        try session.fill()
        try device.start(output: session.makeOutputHandler())
        try session.seek(toFrame: 40)
        #expect(device.pull(frameCount: 2)[0] == [0, 0])
        try session.fill()
        session.play()
        #expect(device.pull(frameCount: 3)[0] == [40, 41, 42])
    }

    @Test("Every output jumps together: stereo pairs and separate Stems stay sample-aligned")
    func jumpKeepsOutputsInStep() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 3)
        let left = (0..<300).map { Float($0) }
        let session = PlaybackSession(stems: [
            PlaybackStem(usbChannels: [1, 2], reader: ArrayStem([left, left.map { -$0 }])),
            PlaybackStem(usbChannels: [3], reader: ArrayStem(base: 5000, frames: 300)),
        ], outputChannelCount: 3)
        try session.fill()
        try device.start(output: session.makeOutputHandler())
        session.play()
        _ = device.pull(frameCount: 7)
        try session.seek(toFrame: 123)
        _ = device.pull(frameCount: 5)
        try session.fill()
        let out = device.pull(frameCount: 3)
        #expect(out[0] == [123, 124, 125] && out[1] == [-123, -124, -125] && out[2] == [5123, 5124, 5125])
    }

    @Test("Jumping back to the start after the end plays the Take again")
    func jumpBackAfterTheEnd() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let session = PlaybackSession(stems: [PlaybackStem(usbChannels: [1], reader: ArrayStem(base: 0, frames: 5))],
                                      outputChannelCount: 1)
        try session.fill()
        try device.start(output: session.makeOutputHandler())
        session.play()
        _ = device.pull(frameCount: 8)
        try session.fill()
        #expect(session.isFinished && session.playedFrames == 5)

        try session.seek(toFrame: 0)
        #expect(!session.isFinished)
        _ = device.pull(frameCount: 1)
        try session.fill()
        #expect(device.pull(frameCount: 5)[0] == [0, 1, 2, 3, 4])
    }

    @Test("A jump into a long Take refills the rings from there and plays on through, frame by frame")
    func jumpIntoALongTake() throws {
        let frames = PlaybackSession.ringFrames * 2
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let session = PlaybackSession(stems: [PlaybackStem(usbChannels: [1], reader: ArrayStem(base: 0, frames: frames))],
                                      outputChannelCount: 1)
        try session.fill()
        try device.start(output: session.makeOutputHandler())
        session.play()
        let target = frames - 3000
        try session.seek(toFrame: target)
        _ = device.pull(frameCount: 256)
        try session.fill()
        #expect(session.fedFrames == frames)
        let out = device.pull(frameCount: 3000)[0]
        #expect(out == (target..<frames).map(Float.init))
        #expect(session.isFinished)
    }

    @Test("USB Channels the interface has no output for are reported and don't play")
    func tooFewOutputs() {
        let session = PlaybackSession(stems: [
            PlaybackStem(usbChannels: [1], reader: ArrayStem(base: 0, frames: 4)),
            PlaybackStem(usbChannels: [17, 18], reader: ArrayStem([[1], [2]])),
        ], outputChannelCount: 16)
        #expect(session.unplayableUSBChannels == [17, 18])
    }
}
