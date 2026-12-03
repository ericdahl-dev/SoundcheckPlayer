import AudioIO
import PlayerLayout
import Testing

@testable import Playback

/// A Stem at the Take's rate, read twice as fast for an interface at double the rate: each sample comes out twice, so
/// output frame 2n is Take frame n. Seeks are in output frames, as AudioFileStemReader's are.
final class DoublingStem: StemReading {
    let samples: [Float]
    var position = 0  // output frames
    var channelCount: Int { 1 }
    init(base: Float, frames: Int) { samples = (0..<frames).map { base + Float($0) } }
    func read(into channels: [UnsafeMutablePointer<Float>], frames: Int) throws -> Int {
        let n = min(frames, samples.count * 2 - position)
        guard n > 0 else { return 0 }
        for i in 0..<n { channels[0][i] = samples[(position + i) / 2] }
        position += n
        return n
    }
    func seek(toFrame frame: Int) throws { position = min(max(frame, 0), samples.count * 2) }
}

/// A Stem whose disk read fails after `failAfter` frames.
final class FailingStem: StemReading {
    struct ReadFailed: Error, CustomStringConvertible { var description: String { "the file went away" } }
    var position = 0
    let failAfter: Int
    var channelCount: Int { 1 }
    init(failAfter: Int) { self.failAfter = failAfter }
    func read(into channels: [UnsafeMutablePointer<Float>], frames: Int) throws -> Int {
        guard position < failAfter else { throw ReadFailed() }
        let n = min(frames, failAfter - position)
        for i in 0..<n { channels[0][i] = Float(position + i) }
        position += n
        return n
    }
    func seek(toFrame frame: Int) throws { position = frame }
}

/// A mono ramp Take on USB 1 at 48 kHz: sample n is n.
private func rampTake(frames: Int, markers: [Int] = []) -> PlaybackItem {
    PlaybackItem(stems: [.init(usbChannels: [1]) { _ in ArrayStem(base: 0, frames: frames) }],
                 sampleRate: 48_000, lengthFrames: frames, markers: markers, sourceRates: [48_000])
}

private func controller(_ device: FakeAudioDevice) -> PlaybackController {
    PlaybackController(device: { device }, feeding: .manual)
}

/// The next event, or nil if none is waiting.
private func nextEvent(_ iterator: inout AsyncStream<PlaybackEvent>.AsyncIterator) async -> PlaybackEvent? {
    await iterator.next()
}

@Suite("Playback controller (#31)")
struct PlaybackControllerTests {
    @Test("Loading opens the device paused at the start, with the status line; Play plays and the position follows")
    func loadAndPlay() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 2)
        let player = controller(device)
        try player.load(rampTake(frames: 48_000))
        var now = player.snapshot()
        #expect(now.state == .paused && now.position == 0)
        #expect(now.lengthSeconds == 1)
        #expect(now.status == "2 outputs at 48 kHz.")
        #expect(device.pull(frameCount: 4)[0] == [0, 0, 0, 0], "paused plays silence")
        player.play()
        #expect(device.pull(frameCount: 4)[0] == [0, 1, 2, 3])
        now = player.snapshot()
        #expect(now.state == .playing && now.position == 4)
    }

    @Test("Playing to the end finishes once, says so on the stream, and Play then starts from the top")
    func finish() async throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let player = controller(device)
        var events = player.events.makeAsyncIterator()
        try player.load(rampTake(frames: 6))
        player.play()
        _ = device.pull(frameCount: 10)
        player.feed()
        #expect(player.snapshot().state == .finished)
        #expect(player.snapshot().position == 6)
        #expect(await nextEvent(&events) == .finished)
        player.play()
        player.feed()
        _ = device.pull(frameCount: 1)  // silence: the audio thread drops what was read before the jump
        player.feed()
        #expect(device.pull(frameCount: 3)[0] == [0, 1, 2], "from the start again")
        player.stop()
        #expect(await nextEvent(&events) == .stopped, "finished was told once, then stopped")
    }

    @Test("A read that fails mid-Take is reported, never a silent stall (architecture review, 2026-12-02)")
    func readFails() async throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let player = controller(device)
        var events = player.events.makeAsyncIterator()
        try player.load(PlaybackItem(stems: [.init(usbChannels: [1]) { _ in FailingStem(failAfter: 5_000) }],
                                     sampleRate: 48_000, lengthFrames: 48_000))
        player.play()
        player.feed()
        let failed = player.snapshot()
        guard case .failed(let why) = failed.state else {
            Issue.record("expected failed, got \(failed.state)")
            return
        }
        #expect(why == "Couldn't read a Stem file. Check that the folder is still there, then press Play again.",
                "a plain sentence that says what to do, never Swift's own error text (#36)")
        #expect(await nextEvent(&events) == .failed(why))
    }

    @Test("A jump lands on the Marker's exact sample, playing or paused")
    func jumpToMarker() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let player = controller(device)
        try player.load(rampTake(frames: 480_000, markers: [96_000, 240_000]))
        player.nextMarker()
        player.feed()
        _ = device.pull(frameCount: 1)  // the audio thread drops what was read before the jump
        player.feed()
        #expect(player.snapshot().position == 96_000)
        player.play()
        #expect(device.pull(frameCount: 3)[0] == [96_000, 96_001, 96_002])
    }

    @Test("A scrub on the progress line lands on the exact sample, paused or playing, and keeps that state (#75)")
    func scrubJump() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let player = controller(device)
        // A 10 s Take on a 300 pt line: a Marker at 4 s has its tick at 120 pt.
        let markers = [192_000]
        try player.load(rampTake(frames: 480_000, markers: markers))

        // Paused: a drag released 3 pt from the tick snaps to the Marker's own frame.
        var drag = PlayheadScrub.Touch(startX: 0)
        drag.move(to: 123)
        player.jump(toFrame: drag.release(at: 123, width: 300, length: 480_000, markers: markers).frame)
        player.feed()
        _ = device.pull(frameCount: 1)
        player.feed()
        #expect(player.snapshot().state == .paused)
        #expect(player.snapshot().position == 192_000)
        player.play()
        #expect(device.pull(frameCount: 3)[0] == [192_000, 192_001, 192_002])

        // Playing: a tap at 75 pt (2.5 s) jumps there and goes on playing.
        let tap = PlayheadScrub.Touch(startX: 75)
        player.jump(toFrame: tap.release(at: 75, width: 300, length: 480_000, markers: markers).frame)
        player.feed()
        _ = device.pull(frameCount: 1)
        player.feed()
        #expect(player.snapshot().state == .playing)
        #expect(device.pull(frameCount: 3)[0] == [120_000, 120_001, 120_002])
    }

    @Test("A skip moves exactly 10 s in Take frames, back or forward, playing or paused, clamped to the start and the end (#68)")
    func skipTen() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let player = controller(device)
        try player.load(rampTake(frames: 1_440_000))  // 30 s
        player.jump(toFrame: 600_000)

        // Paused: forward lands on the exact sample 10 s on, and stays paused.
        player.skip(seconds: 10)
        player.feed()
        _ = device.pull(frameCount: 1)
        player.feed()
        #expect(player.snapshot().state == .paused)
        #expect(player.snapshot().position == 1_080_000)
        player.play()
        #expect(device.pull(frameCount: 3)[0] == [1_080_000, 1_080_001, 1_080_002])

        // Playing: back 10 s from 1_080_003 and it goes on playing.
        player.skip(seconds: -10)
        player.feed()
        _ = device.pull(frameCount: 1)
        player.feed()
        #expect(player.snapshot().state == .playing)
        #expect(device.pull(frameCount: 3)[0] == [600_003, 600_004, 600_005])

        // Clamped: 5 s from the start goes to 0; 4 s from the end goes to the end.
        player.pause()
        player.jump(toFrame: 240_000)
        player.skip(seconds: -10)
        #expect(player.snapshot().position == 0)
        player.jump(toFrame: 1_440_000 - 192_000)
        player.skip(seconds: 10)
        #expect(player.snapshot().position == 1_440_000)
    }

    @Test("A skip counts 10 s at the Take's own rate: 441 000 frames in a 44.1 kHz Take (#68)")
    func skipAtTakeRate() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1, sampleRate: 44_100)
        let player = controller(device)
        try player.load(PlaybackItem(stems: [.init(usbChannels: [1]) { _ in ArrayStem(base: 0, frames: 882_000) }],
                                     sampleRate: 44_100, lengthFrames: 882_000, sourceRates: [44_100]))
        player.skip(seconds: 10)
        #expect(player.snapshot().position == 441_000)
    }

    @Test("Next Marker goes to the first after the position, or the end; previous skips one just passed within 2 s")
    func markerRules() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let player = controller(device)
        try player.load(rampTake(frames: 480_000, markers: [240_000, 96_000]))
        player.jump(toFrame: 100_000)
        player.nextMarker()
        #expect(player.snapshot().position == 240_000)
        player.nextMarker()
        #expect(player.snapshot().position == 480_000, "no Marker after: the end")
        player.jump(toFrame: 240_000 + 48_000)  // 1 s after the second Marker
        player.previousMarker()
        #expect(player.snapshot().position == 96_000, "within the grace: the one before")
        player.jump(toFrame: 96_000 + 3 * 48_000)  // 3 s after the first
        player.previousMarker()
        #expect(player.snapshot().position == 96_000)
        player.jumpToStart()
        #expect(player.snapshot().position == 0)
        player.jump(toFrame: -5)
        #expect(player.snapshot().position == 0, "kept within the Take")
    }

    @Test("At another interface rate, positions stay in Take frames and a Marker still lands on its sample")
    func convertingRate() throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1, sampleRate: 96_000)
        let player = controller(device)
        try player.load(PlaybackItem(stems: [.init(usbChannels: [1]) { _ in DoublingStem(base: 0, frames: 48_000) }],
                                     sampleRate: 48_000, lengthFrames: 48_000, markers: [1_000], sourceRates: [48_000]))
        #expect(player.snapshot().status == "1 output at 96 kHz. Converting from 48 kHz.")
        #expect(player.snapshot().lengthSeconds == 1)
        player.nextMarker()
        player.feed()
        _ = device.pull(frameCount: 1)
        player.feed()
        player.play()
        #expect(device.pull(frameCount: 4)[0] == [1_000, 1_000, 1_001, 1_001], "Take frame 1000, at double rate")
        #expect(player.snapshot().position == 1_002, "4 output frames are 2 Take frames")
    }

    @Test("Stop unloads, says so, and leaves the controller ready for another load")
    func stopAndReload() async throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let player = controller(device)
        var events = player.events.makeAsyncIterator()
        try player.load(rampTake(frames: 100))
        player.stop()
        #expect(player.snapshot().state == .stopped)
        #expect(await nextEvent(&events) == .stopped)
        try player.load(rampTake(frames: 100))
        #expect(player.snapshot().state == .paused)
    }

    @Test("Losing the interface pauses where it was, stops the output, and says so once (#6)")
    func interfaceLost() async throws {
        let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let player = controller(device)
        var events = player.events.makeAsyncIterator()
        try player.load(rampTake(frames: 48_000))
        player.play()
        _ = device.pull(frameCount: 100)
        player.interfaceLost("The interface was unplugged.")
        player.interfaceLost("The interface was unplugged.")
        let now = player.snapshot()
        #expect(now.state == .paused)
        #expect(now.position == 100, "kept where it was")
        #expect(!device.isOutputRunning, "never plays on to the wrong output")
        #expect(await nextEvent(&events) == .interfaceLost("The interface was unplugged."))
        player.stop()
        #expect(await nextEvent(&events) == .stopped, "lost was told once")
    }

    @Test("Play after the interface is lost opens it again and goes on from the position, never on its own (#6)")
    func playAfterInterfaceLost() throws {
        let first = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        let second = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: 1)
        var devices = [first, second]
        let player = PlaybackController(device: { devices.removeFirst() }, feeding: .manual)
        try player.load(rampTake(frames: 48_000))
        player.play()
        _ = first.pull(frameCount: 100)
        player.interfaceLost("Playback was interrupted.")
        player.jump(toFrame: 200)
        #expect(player.snapshot().position == 200, "jumps still move the position while lost")
        #expect(player.snapshot().state == .paused, "no auto-resume")
        player.play()
        #expect(second.isOutputRunning)
        player.feed()
        _ = second.pull(frameCount: 1)  // the audio thread drops what was read before the jump
        player.feed()
        #expect(second.pull(frameCount: 3)[0] == [200, 201, 202])
        #expect(player.snapshot().state == .playing)
    }

    @Test("A device that can't open makes load throw and leaves nothing loaded")
    func deviceFails() {
        struct NoDevice: Error {}
        let player = PlaybackController(device: { throw NoDevice() }, feeding: .manual)
        #expect(throws: NoDevice.self) { try player.load(rampTake(frames: 100)) }
        #expect(player.snapshot().state == .stopped)
    }
}
