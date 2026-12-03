import Testing

@testable import PlayerLayout

/// A 4-minute Take at 48 kHz on a 300 pt progress line: 1 pt is 38 400 frames, 0.8 s.
private let length = 240 * 48_000
private let width = 300.0

@Suite("Dragging the playhead and tapping the progress line (#75)")
struct PlayheadScrubTests {
    @Test("A point on the line is that share of the Take: the start, the middle and the end")
    func mapping() {
        #expect(PlayheadScrub.target(x: 0, width: width, length: length, markers: []).frame == 0)
        #expect(PlayheadScrub.target(x: 150, width: width, length: length, markers: []).frame == 5_760_000, "2:00")
        #expect(PlayheadScrub.target(x: 75, width: width, length: length, markers: []).frame == 2_880_000, "1:00")
        #expect(PlayheadScrub.target(x: 300, width: width, length: length, markers: []).frame == length)
    }

    @Test("A drag past either end is clamped: past the right end lands on the length, past the left on the start")
    func clamping() {
        #expect(PlayheadScrub.target(x: 420, width: width, length: length, markers: []).frame == length)
        #expect(PlayheadScrub.target(x: -30, width: width, length: length, markers: []).frame == 0)
        #expect(PlayheadScrub.target(x: 50, width: 0, length: length, markers: []).frame == 0, "no line yet")
    }

    /// Markers at 1:00 (75 pt), 1:03 (78.75 pt) and 3:20 (250 pt).
    private let markers = [2_880_000, 3_024_000, 9_600_000]

    @Test("Within 8 pt of a Marker tick the target is the Marker's exact frame; beyond 8 pt it isn't")
    func snapping() {
        #expect(PlayheadScrub.target(x: 70, width: width, length: length, markers: markers) == .init(frame: 2_880_000, marker: 0))
        #expect(PlayheadScrub.target(x: 255, width: width, length: length, markers: markers) == .init(frame: 9_600_000, marker: 2))
        #expect(PlayheadScrub.target(x: 86.75, width: width, length: length, markers: markers) == .init(frame: 3_024_000, marker: 1),
                "8 pt exactly still snaps")
        #expect(PlayheadScrub.target(x: 87, width: width, length: length, markers: markers) == .init(frame: 3_340_800),
                "8.25 pt past 1:03: where the finger is")
        #expect(PlayheadScrub.target(x: 150, width: width, length: length, markers: markers) == .init(frame: 5_760_000))
    }

    @Test("Between two close Marker ticks the target snaps to the nearer one")
    func nearestOfTwo() {
        #expect(PlayheadScrub.target(x: 78, width: width, length: length, markers: markers) == .init(frame: 3_024_000, marker: 1))
        #expect(PlayheadScrub.target(x: 76, width: width, length: length, markers: markers) == .init(frame: 2_880_000, marker: 0))
    }

    @Test("A Marker past the length is no tick, so nothing snaps to it")
    func markerPastTheEnd() {
        #expect(PlayheadScrub.target(x: 298, width: width, length: length, markers: [length + 48_000]) == .init(frame: 11_443_200))
    }

    @Test("A tap shows no preview and jumps on release to where it landed")
    func tap() {
        var touch = PlayheadScrub.Touch(startX: 150)
        touch.move(to: 152)
        #expect(touch.isDrag == false)
        #expect(touch.preview(width: width, length: length, markers: markers) == nil, "the head and clock stay put")
        #expect(touch.release(at: 152, width: width, length: length, markers: markers) == .init(frame: 5_836_800))
    }

    @Test("A drag shows where it would land while moving, stays a drag back near its start, and jumps on release")
    func drag() {
        var touch = PlayheadScrub.Touch(startX: 150)
        touch.move(to: 70)
        #expect(touch.isDrag)
        #expect(touch.preview(width: width, length: length, markers: markers) == .init(frame: 2_880_000, marker: 0), "snapped to 1:00")
        touch.move(to: 151)
        #expect(touch.preview(width: width, length: length, markers: markers) == .init(frame: 5_798_400), "still a drag")
        #expect(touch.release(at: 500, width: width, length: length, markers: markers) == .init(frame: length), "clamped")
    }

    @Test("VoiceOver: swiping up or down moves 10 s, clamped at the start and the end")
    func voiceOverSteps() {
        #expect(PlayheadScrub.step(position: 2_880_000, forward: true, sampleRate: 48_000, length: length) == 3_360_000)
        #expect(PlayheadScrub.step(position: 2_880_000, forward: false, sampleRate: 48_000, length: length) == 2_400_000)
        #expect(PlayheadScrub.step(position: 240_000, forward: false, sampleRate: 48_000, length: length) == 0, "5 s in: the start")
        #expect(PlayheadScrub.step(position: length - 96_000, forward: true, sampleRate: 48_000, length: length) == length, "2 s left: the end")
        #expect(PlayheadScrub.step(position: 0, forward: true, sampleRate: 44_100, length: 10 * 44_100) == 441_000)
    }

    @Test("VoiceOver reads the position in words: \"1 minute 23 seconds of 4 minutes\"")
    func spokenValue() {
        #expect(PlayheadScrub.spoken(position: 83 * 48_000, length: length, sampleRate: 48_000) == "1 minute 23 seconds of 4 minutes")
        #expect(PlayheadScrub.spoken(position: 0, length: 61 * 48_000, sampleRate: 48_000) == "0 seconds of 1 minute 1 second")
        #expect(PlayheadScrub.spoken(position: 3_723 * 48_000, length: 7_200 * 48_000, sampleRate: 48_000)
                == "1 hour 2 minutes 3 seconds of 2 hours")
    }
}
