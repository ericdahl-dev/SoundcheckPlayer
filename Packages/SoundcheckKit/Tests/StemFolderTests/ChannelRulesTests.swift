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

    @Test("A numbered stereo file whose next channel is another file's number: track numbers, packed in order (#62)")
    func pairCollidesMeansTrackOrder() {
        let result = ChannelRules.automatic([stereo("03 Keys.wav"), mono("04 Gtr.wav")])
        #expect(result == [
            ChannelAssignment(file: "03 Keys.wav", channels: [1, 2]),
            ChannelAssignment(file: "04 Gtr.wav", channels: [3]),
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

    @Test("A numbered stereo file colliding with the next number means track numbers: files pack in number order (#62)")
    func trackOrder() {
        // Scarlett (Cambridge-MT): names and channel counts only, no audio.
        let files = [stereo("01_Drums.wav"), stereo("02_Percussion1.wav"), stereo("03_Percussion2.wav"), stereo("04_Cymbals.wav"),
                     mono("05_Maracas.wav"), mono("06_Cabasa.wav"), mono("07_Bass1.wav"), mono("08_Bass2.wav"),
                     stereo("09_Piano1.wav"), stereo("10_Piano2.wav"), stereo("11_ElecPianoPad.wav"), stereo("12_Synth.wav"),
                     stereo("13_Strings.wav")]
        #expect(ChannelRules.automatic(files.reversed()) == [
            ChannelAssignment(file: "01_Drums.wav", channels: [1, 2]),
            ChannelAssignment(file: "02_Percussion1.wav", channels: [3, 4]),
            ChannelAssignment(file: "03_Percussion2.wav", channels: [5, 6]),
            ChannelAssignment(file: "04_Cymbals.wav", channels: [7, 8]),
            ChannelAssignment(file: "05_Maracas.wav", channels: [9]),
            ChannelAssignment(file: "06_Cabasa.wav", channels: [10]),
            ChannelAssignment(file: "07_Bass1.wav", channels: [11]),
            ChannelAssignment(file: "08_Bass2.wav", channels: [12]),
            ChannelAssignment(file: "09_Piano1.wav", channels: [13, 14]),
            ChannelAssignment(file: "10_Piano2.wav", channels: [15, 16]),
            ChannelAssignment(file: "11_ElecPianoPad.wav", channels: [17, 18]),
            ChannelAssignment(file: "12_Synth.wav", channels: [19, 20]),
            ChannelAssignment(file: "13_Strings.wav", channels: [21, 22]),
        ])
    }

    @Test("In track order, unnumbered files follow the last numbered channel in natural order")
    func trackOrderThenUnnumbered() {
        let result = ChannelRules.automatic([mono("Click.wav"), stereo("01 Drums.wav"), mono("02 Bass.wav"), stereo("Ambience.wav")])
        #expect(result == [
            ChannelAssignment(file: "01 Drums.wav", channels: [1, 2]),
            ChannelAssignment(file: "02 Bass.wav", channels: [3]),
            ChannelAssignment(file: "Ambience.wav", channels: [5, 6]),
            ChannelAssignment(file: "Click.wav", channels: [4]),
        ])
    }

    @Test("A folder numbered by channel, with stereo pairs, stays as channels")
    func channelNumberedStereoPairs() {
        let result = ChannelRules.automatic([mono("01 Kick.wav"), stereo("03 OH.wav"), mono("05 Snare.wav")])
        #expect(result == [
            ChannelAssignment(file: "01 Kick.wav", channels: [1]),
            ChannelAssignment(file: "03 OH.wav", channels: [3, 4]),
            ChannelAssignment(file: "05 Snare.wav", channels: [5]),
        ])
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
