import Testing

@testable import Playback

@Suite("Status line wording")
struct PlaybackStatusTests {
    @Test("Rates read as kHz", arguments: [(44_100.0, "44.1 kHz"), (48_000.0, "48 kHz"), (88_200.0, "88.2 kHz"), (96_000.0, "96 kHz")])
    func rate(hz: Double, text: String) {
        #expect(PlaybackStatus.rate(hz) == text)
    }

    @Test("Channels read as ranges",
          arguments: [([7], "7"), ([3, 4], "3–4"), ([3, 4, 5, 7, 12, 13], "3–5, 7 and 12–13"), ([1, 3], "1 and 3"),
                      ([18, 3, 4], "3–4 and 18")])
    func ranges(channels: [Int], text: String) {
        #expect(PlaybackStatus.ranges(channels) == text)
    }

    @Test("Everything plays at the same rate: just the output")
    func plain() {
        #expect(PlaybackStatus.text(outputs: 18, outputRate: 48_000, sourceRates: [48_000], usedChannels: Array(1...16),
                                    unplayableChannels: []) == "18 outputs at 48 kHz.")
    }

    @Test("Another rate says what it converts from, once per rate")
    func converting() {
        #expect(PlaybackStatus.text(outputs: 18, outputRate: 48_000, sourceRates: [44_100, 44_100, 96_000], usedChannels: [1, 2],
                                    unplayableChannels: []) == "18 outputs at 48 kHz. Converting from 44.1 and 96 kHz.")
    }

    @Test("On a phone's speaker or headphones, it says only 1–2 play and how to hear the rest (Eric's iPhone, 2026-12-02)")
    func phoneSpeaker() {
        let used = [1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 13, 14, 15, 16, 17, 18]
        #expect(PlaybackStatus.text(outputs: 2, outputRate: 44_100, sourceRates: [48_000], usedChannels: used,
                                    unplayableChannels: used.filter { $0 > 2 })
                == "2 outputs at 44.1 kHz. Converting from 48 kHz. Only channels 1–2 play here. Connect the mixer to hear all 16.")
    }

    @Test("A Take with nothing on 1–2 says none of it plays here")
    func phoneSpeakerNothingAudible() {
        #expect(PlaybackStatus.text(outputs: 2, outputRate: 48_000, sourceRates: [48_000], usedChannels: [3, 4, 5],
                                    unplayableChannels: [3, 4, 5])
                == "2 outputs at 48 kHz. Nothing on channels 1–2 to play here. Connect the mixer to hear all 3.")
    }

    @Test("An interface with too few outputs names the missing channels as ranges")
    func tooFewOutputs() {
        #expect(PlaybackStatus.text(outputs: 16, outputRate: 48_000, sourceRates: [48_000], usedChannels: Array(1...18),
                                    unplayableChannels: [17, 18])
                == "16 outputs at 48 kHz. No output for channels 17–18.")
    }

    @Test("Files with no channel are counted")
    func unassigned() {
        #expect(PlaybackStatus.text(outputs: 18, outputRate: 48_000, sourceRates: [48_000], usedChannels: [1],
                                    unplayableChannels: [], unassignedFiles: 1)
                == "18 outputs at 48 kHz. 1 file has no channel and won't play.")
        #expect(PlaybackStatus.text(outputs: 18, outputRate: 48_000, sourceRates: [48_000], usedChannels: [1],
                                    unplayableChannels: [], unassignedFiles: 3)
                == "18 outputs at 48 kHz. 3 files have no channel and won't play.")
    }
}
