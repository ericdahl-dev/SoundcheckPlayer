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
}
