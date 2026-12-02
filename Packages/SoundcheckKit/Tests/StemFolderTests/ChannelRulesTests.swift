import Testing

@testable import StemFolder

private func mono(_ name: String) -> StemFileInfo { StemFileInfo(name: name, channelCount: 1) }
private func stereo(_ name: String) -> StemFileInfo { StemFileInfo(name: name, channelCount: 2) }

@Suite("Channel rules for a folder of Stems (#23)")
struct ChannelRulesTests {
    @Test("A leading track number is the channel, with any common separator",
          arguments: [("01 Kick.wav", 1), ("1-Kick.wav", 1), ("12 Vox.m4a", 12), ("03_Snare.aif", 3), ("4. Bass.flac", 4),
                      ("05Kick.wav", 5), ("  7 Gtr.wav", 7)])
    func leadingNumber(name: String, channel: Int) {
        #expect(ChannelRules.leadingNumber(name) == channel)
    }

    @Test("Names without a usable number have none: no digits first, zero, or past the last channel",
          arguments: ["Kick.wav", "Kick 01.wav", "00 Click.wav", "808 Kick.wav", "2026-12-02 Mix.wav", "33 Extra.wav"])
    func noLeadingNumber(name: String) {
        #expect(ChannelRules.leadingNumber(name) == nil)
    }

    @Test("A number is a channel only up to the limit")
    func numberWithinLimit() {
        #expect(ChannelRules.leadingNumber("18 Talkback.wav", limit: 18) == 18)
        #expect(ChannelRules.leadingNumber("19 Click.wav", limit: 18) == nil)
    }

    @Test("Natural order puts 2 before 10, and ignores case")
    func naturalOrder() {
        let names = ["10 Vox", "2 Snare", "1 Kick", "bass", "Acoustic", "Track 10", "Track 9"]
        #expect(names.sorted(by: ChannelRules.naturalOrder) == ["1 Kick", "2 Snare", "10 Vox", "Acoustic", "bass", "Track 9", "Track 10"])
    }

    @Test("Numbered files go to their number")
    func numbered() {
        let result = ChannelRules.automatic([mono("03 Snare.wav"), mono("01 Kick.wav"), mono("12 Vox.wav")])
        #expect(result == [
            ChannelAssignment(file: "01 Kick.wav", channels: [1]),
            ChannelAssignment(file: "03 Snare.wav", channels: [3]),
            ChannelAssignment(file: "12 Vox.wav", channels: [12]),
        ])
    }

    @Test("Unnumbered files fill the lowest free channels in natural order, after the numbered ones have theirs")
    func unnumberedFillGaps() {
        let result = ChannelRules.automatic([mono("Vox.wav"), mono("02 Snare.wav"), mono("Bass.wav"), mono("Keys.wav")])
        #expect(result == [
            ChannelAssignment(file: "02 Snare.wav", channels: [2]),
            ChannelAssignment(file: "Bass.wav", channels: [1]),
            ChannelAssignment(file: "Keys.wav", channels: [3]),
            ChannelAssignment(file: "Vox.wav", channels: [4]),
        ])
    }

    @Test("A numbered stereo file takes its number and the next")
    func numberedStereo() {
        let result = ChannelRules.automatic([stereo("07 Keys.wav"), mono("01 Kick.wav")])
        #expect(result == [
            ChannelAssignment(file: "01 Kick.wav", channels: [1]),
            ChannelAssignment(file: "07 Keys.wav", channels: [7, 8]),
        ])
    }

    @Test("An unnumbered stereo file takes the lowest free odd-even pair, as mixers link channels")
    func unnumberedStereoOnALinkedPair() {
        let result = ChannelRules.automatic([mono("01 Kick.wav"), stereo("Keys.wav"), mono("Vox.wav")])
        #expect(result == [
            ChannelAssignment(file: "01 Kick.wav", channels: [1]),
            ChannelAssignment(file: "Keys.wav", channels: [3, 4]),
            ChannelAssignment(file: "Vox.wav", channels: [2]),
        ])
    }

    @Test("Two files with one number: the first in natural order keeps it, the other goes to the lowest free channel")
    func numberTaken() {
        let result = ChannelRules.automatic([mono("01 Kick In.wav"), mono("01 Kick Out.wav"), mono("02 Snare.wav")])
        #expect(result == [
            ChannelAssignment(file: "01 Kick In.wav", channels: [1]),
            ChannelAssignment(file: "01 Kick Out.wav", channels: [3], note: .numberTaken(1)),
            ChannelAssignment(file: "02 Snare.wav", channels: [2]),
        ])
    }

    @Test("A numbered stereo file whose next channel is taken moves to the lowest free pair, and says so")
    func pairDidNotFit() {
        let result = ChannelRules.automatic([stereo("03 Keys.wav"), mono("04 Gtr.wav")])
        #expect(result == [
            ChannelAssignment(file: "03 Keys.wav", channels: [1, 2], note: .pairDidNotFit(3)),
            ChannelAssignment(file: "04 Gtr.wav", channels: [4]),
        ])
    }

    @Test("A stereo file numbered on the last channel doesn't fit there")
    func pairPastTheEnd() {
        let result = ChannelRules.automatic([stereo("18 Room.wav")], channelLimit: 18)
        #expect(result == [ChannelAssignment(file: "18 Room.wav", channels: [1, 2], note: .pairDidNotFit(18))])
    }

    @Test("Files past the last free channel don't play, and say so")
    func tooManyFiles() {
        let files = (1...3).map { mono("Track \($0).wav") } + [stereo("Track 4 Stereo.wav")]
        let result = ChannelRules.automatic(files, channelLimit: 3)
        #expect(result.map(\.channels) == [[1], [2], [3], []])
        #expect(result.last?.note == .noFreeChannel)
    }

    @Test("A 2-track mix alone goes to channels 1 and 2")
    func twoTrackMix() {
        #expect(ChannelRules.automatic([stereo("Board Mix.wav")]) == [ChannelAssignment(file: "Board Mix.wav", channels: [1, 2])])
    }

    @Test("No files, no assignments")
    func empty() {
        #expect(ChannelRules.automatic([]).isEmpty)
    }
}
