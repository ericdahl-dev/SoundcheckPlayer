#if canImport(AVFAudio)
import AudioIO
import Foundation
import Playback
import TakeFile
import Testing

@testable import ShowTakes

/// Plays the first Take of the fixture Show in `picked` out of a fake interface, and returns what each output got.
private func play(_ picked: URL, outputs: Int = 2, frames: Int = 4_800) throws -> (out: [[Float]], status: String?) {
    try play(ShowRecorderFolder(picked: picked), outputs: outputs, frames: frames)
}

/// Plays the first Take of the fixture Show in `folder` out of a fake interface, and returns what each output got.
func play(_ folder: ShowRecorderFolder, outputs: Int = 2, frames: Int = 4_800) throws -> (out: [[Float]], status: String?) {
    let take = try #require(folder.takes(ofShow: FixtureShow.name).first)
    let device = FakeAudioDevice(inputChannelCount: 0, outputChannelCount: outputs)
    let player = PlaybackController(device: { device }, feeding: .manual)
    try player.load(PlaybackItem(take: take))
    player.play()
    var out = [[Float]](repeating: [], count: outputs)
    while out[0].count < frames {
        player.feed()
        for (c, samples) in device.pull(frameCount: 512).enumerated() { out[c] += samples }
    }
    return (out.map { Array($0.prefix(frames)) }, player.snapshot().status)
}

@Suite("Channel rules for Takes (#5)")
struct TakeRulesTests {
    @Test("When the Device copy has Gaps and the Drive copy doesn't, the Drive copy plays")
    func gapsOnOneCopy() throws {
        let picked = try FixtureShow.folder()
        let gap = 1_000..<2_000
        // On My iPhone › ShowRecorder holds the Device's Shows; Show folders beside it are the Drive's.
        try FixtureShow.writeTake(in: picked.appending(path: "Shows"), stems: [.init(usbChannel: 1, levels: [0.5])],
                                  silent: [gap], gaps: [.init(copy: .device, start: gap.lowerBound, end: gap.upperBound)])
        try FixtureShow.writeTake(in: picked, stems: [.init(usbChannel: 1, levels: [0.25])],
                                  gaps: [.init(copy: .device, start: gap.lowerBound, end: gap.upperBound)])
        let played = try play(picked)
        #expect(played.out[0].allSatisfy { $0 == 0.25 }, "the Drive copy, Gap and all")
        #expect(played.status == "2 outputs at 48 kHz.")
    }

    @Test("A stereo Stem goes to both returns of its pair, left then right")
    func stereoPair() throws {
        let picked = try FixtureShow.folder()
        try FixtureShow.writeTake(in: picked, stems: [.init(usbChannel: 3, levels: [0.25, -0.75])])
        let played = try play(picked, outputs: 4)
        #expect(played.out[2].allSatisfy { $0 == 0.25 })
        #expect(played.out[3].allSatisfy { $0 == -0.75 })
    }

    @Test("Each Stem carries its name, for its meter's label (#25)")
    func stemNames() throws {
        let picked = try FixtureShow.folder()
        try FixtureShow.writeTake(in: picked, stems: [.init(usbChannel: 1, levels: [0.5]), .init(usbChannel: 3, levels: [0.25, 0.25])])
        let take = try #require(ShowRecorderFolder(picked: picked).takes(ofShow: FixtureShow.name).first)
        let item = PlaybackItem(take: take)
        #expect(item.stems.map(\.name) == ["Source 1", "Source 3"])
        #expect(item.meterStems == [.init(name: "Source 1", usbChannels: [1]), .init(name: "Source 3", usbChannels: [3, 4])])
    }

    @Test("Returns with no Stem stay silent, such as a channel that wasn't armed")
    func silentReturns() throws {
        let picked = try FixtureShow.folder()
        try FixtureShow.writeTake(in: picked, stems: [.init(usbChannel: 1, levels: [0.5]), .init(usbChannel: 3, levels: [0.125])])
        let played = try play(picked, outputs: 4)
        #expect(played.out[0].allSatisfy { $0 == 0.5 } && played.out[2].allSatisfy { $0 == 0.125 })
        #expect(played.out[1].allSatisfy { $0 == 0 } && played.out[3].allSatisfy { $0 == 0 })
    }

    @Test("Too few outputs: the channels that won't play are named, and the rest play")
    func tooFewOutputs() throws {
        let picked = try FixtureShow.folder()
        try FixtureShow.writeTake(in: picked, stems: (1...6).map { .init(usbChannel: $0, levels: [Float($0) / 16]) })
        let played = try play(picked, outputs: 4)
        #expect(played.status == "4 outputs at 48 kHz. No output for channels 5–6.")
        for c in 0..<4 { #expect(played.out[c].allSatisfy { $0 == Float(c + 1) / 16 }) }
    }

    @Test("When both copies have Gaps, the Gaps play as silence and the status says so in plain words")
    func gapsOnBothCopies() throws {
        let picked = try FixtureShow.folder()
        let rate = FixtureShow.rate
        let frames = 4 * rate
        let deviceGap = rate..<(2 * rate)
        let driveGap = (2 * rate)..<(3 * rate)
        let gaps: [TakeMetadata.Gap] = [.init(copy: .device, start: deviceGap.lowerBound, end: deviceGap.upperBound),
                                        .init(copy: .drive, start: driveGap.lowerBound, end: driveGap.upperBound)]
        try FixtureShow.writeTake(in: picked.appending(path: "Shows"), stems: [.init(usbChannel: 1, levels: [0.5])],
                                  frames: frames, silent: [deviceGap], gaps: gaps)
        try FixtureShow.writeTake(in: picked, stems: [.init(usbChannel: 1, levels: [0.5])], frames: frames, silent: [driveGap], gaps: gaps)
        let played = try play(picked, frames: frames)
        #expect(played.out[0][deviceGap].allSatisfy { $0 == 0 }, "the Device copy plays, its Gap silent")
        #expect(played.out[0][driveGap].allSatisfy { $0 == 0.5 })
        #expect(played.status == "2 outputs at 48 kHz. Both copies have Gaps: 0:01–0:02 plays as silence.")
    }

    @Test("A Drive folder on its own is read as the Drive copy, and its Gaps are said with the Device copy missing")
    func driveFolderAlone() throws {
        let picked = try FixtureShow.folder()
        let rate = FixtureShow.rate
        let gaps = [rate..<(2 * rate), (3 * rate)..<(3 * rate + 10)]
        try FixtureShow.writeTake(in: picked, stems: [.init(usbChannel: 1, levels: [0.5])], frames: 4 * rate, silent: gaps,
                                  gaps: gaps.map { .init(copy: .drive, start: $0.lowerBound, end: $0.upperBound) })
        let played = try play(picked, frames: 4 * rate)
        #expect(played.out[0][gaps[0]].allSatisfy { $0 == 0 })
        #expect(played.status == "2 outputs at 48 kHz. The Drive copy has Gaps and its Device copy isn't here: "
            + "0:01–0:02 and 0:03–0:04 play as silence.")
    }

    @Test("A Repaired copy plays with nothing said; a failed Repair leaves only its own stretch silent")
    func repairs() throws {
        let rate = FixtureShow.rate
        let first = rate..<(2 * rate)
        let second = (2 * rate)..<(3 * rate)
        let gaps = [first, second].map { TakeMetadata.Gap(copy: .device, start: $0.lowerBound, end: $0.upperBound) }
        let repaired = try FixtureShow.folder()
        try FixtureShow.writeTake(in: repaired.appending(path: "Shows"), stems: [.init(usbChannel: 1, levels: [0.5])], frames: 4 * rate,
                                  gaps: gaps, repairs: gaps.map { .init(copy: .device, start: $0.start, end: $0.end, outcome: .repaired) })
        #expect(try play(repaired, frames: 4 * rate).status == "2 outputs at 48 kHz.")

        let failed = try FixtureShow.folder()
        try FixtureShow.writeTake(in: failed.appending(path: "Shows"), stems: [.init(usbChannel: 1, levels: [0.5])], frames: 4 * rate,
                                  silent: [second], gaps: gaps,
                                  repairs: [.init(copy: .device, start: first.lowerBound, end: first.upperBound, outcome: .repaired),
                                            .init(copy: .device, start: second.lowerBound, end: second.upperBound, outcome: .failed)])
        #expect(try play(failed, frames: 4 * rate).status
            == "2 outputs at 48 kHz. The Device copy has Gaps and its Drive copy isn't here: 0:02–0:03 plays as silence.")
    }
}
#endif
