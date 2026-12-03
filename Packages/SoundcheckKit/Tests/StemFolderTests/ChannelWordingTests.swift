import Testing

@testable import StemFolder

@Suite("Wording for a Stem's channels (#36)")
struct ChannelWordingTests {
    @Test("VoiceOver reads channel numbers as words")
    func spokenChannels() {
        #expect(ChannelWording.spoken([]) == "Not assigned")
        #expect(ChannelWording.spoken([3]) == "Channel 3")
        #expect(ChannelWording.spoken([1, 2]) == "Channels 1 and 2")
    }

    @Test("A stereo Stem that moved says where it went")
    func pairMoved() {
        let moved = ChannelAssignment(file: "05 Keys.wav", channels: [7, 8], note: .pairDidNotFit(5))
        #expect(ChannelWording.note(moved) == "Stereo: 5 and 6 aren't both free, so it moved to 7-8.")
    }

    @Test("A Stem whose number was taken says where it went")
    func numberTaken() {
        let moved = ChannelAssignment(file: "03 Snare 2.wav", channels: [4], note: .numberTaken(3))
        #expect(ChannelWording.note(moved) == "Another Stem is numbered 3, so this one moved to 4.")
    }

    @Test("A Stem with no free channel says it won't play")
    func noFreeChannel() {
        let left = ChannelAssignment(file: "33 Extra.wav", channels: [], note: .noFreeChannel)
        #expect(ChannelWording.note(left) == "No free channel, so it won't play.")
    }

    @Test("A Stem on its own number has no note")
    func noNote() {
        #expect(ChannelWording.note(ChannelAssignment(file: "01 Kick.wav", channels: [1])) == nil)
    }

    @Test("A choice on the mapping screen says which file is there already")
    func choice() {
        #expect(ChannelWording.choice(ChannelChoice(channels: [5], takenBy: [])) == "5")
        #expect(ChannelWording.choice(ChannelChoice(channels: [3, 4], takenBy: ["Snare.wav"])) == "3-4, used by Snare.wav")
        #expect(ChannelWording.choice(ChannelChoice(channels: [1, 2], takenBy: ["01 Kick.wav", "02 Snare.wav"]))
            == "1-2, used by 01 Kick.wav and 02 Snare.wav")
    }

    @Test("Before Play: two files on one channel, in channel order, then channels the interface doesn't have")
    func conflicts() {
        let lines = ChannelWording.conflicts(collisions: [4: ["Keys.wav", "Snare.wav"], 1: ["01 Kick.wav", "Room.wav"]],
                                             channelsPastOutputs: [19, 20], outputCount: 18)
        #expect(lines == [
            "Channel 1 plays 01 Kick.wav and Room.wav together.",
            "Channel 4 plays Keys.wav and Snare.wav together.",
            "Channels 19 and 20 won't play: the interface has 18 outputs.",
        ])
    }

    @Test("With no interface, only channels past 32 are flagged; a clean mapping says nothing")
    func offlineConflicts() {
        #expect(ChannelWording.conflicts(collisions: [:], channelsPastOutputs: [33], outputCount: nil)
            == ["Channel 33 won't play: there are only 32 channels."])
        #expect(ChannelWording.conflicts(collisions: [:], channelsPastOutputs: [], outputCount: 18).isEmpty)
    }

    @Test("Channels and pairs of inputs take \"are\"; one channel or the aux return alone takes \"is\"")
    func plural() {
        #expect(ChannelWording.isPlural("Channels 1-16"))
        #expect(ChannelWording.isPlural("Channel 3 and the aux return"))
        #expect(ChannelWording.isPlural("Channels 1-2, 5 and the aux return"))
        #expect(!ChannelWording.isPlural("Channel 3"))
        #expect(!ChannelWording.isPlural("The aux return"))
    }
}
