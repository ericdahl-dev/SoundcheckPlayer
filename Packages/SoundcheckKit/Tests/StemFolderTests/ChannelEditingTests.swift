import Testing

@testable import StemFolder

private let assignments = [
    ChannelAssignment(file: "01 Kick.wav", channels: [1]),
    ChannelAssignment(file: "02 Snare.wav", channels: [2]),
    ChannelAssignment(file: "Keys.wav", channels: [3, 4]),
    ChannelAssignment(file: "Click.wav", channels: []),
]

@Suite("Editing a Folder of Stems' channels on the mapping screen (#23)")
struct ChannelEditingTests {
    @Test("A mono file can go on any channel up to the limit, and says which file is there already")
    func monoChoices() {
        let choices = ChannelEditing.choices(for: "Click.wav", channelCount: 1, in: assignments, limit: 5)
        #expect(choices == [
            ChannelChoice(channels: [1], takenBy: ["01 Kick.wav"]),
            ChannelChoice(channels: [2], takenBy: ["02 Snare.wav"]),
            ChannelChoice(channels: [3], takenBy: ["Keys.wav"]),
            ChannelChoice(channels: [4], takenBy: ["Keys.wav"]),
            ChannelChoice(channels: [5], takenBy: []),
        ])
    }

    @Test("A stereo file takes two channels: a pair is free only when both are, and the last channel can't start one")
    func stereoChoices() {
        let choices = ChannelEditing.choices(for: "Keys.wav", channelCount: 2, in: assignments, limit: 6)
        #expect(choices == [
            ChannelChoice(channels: [1, 2], takenBy: ["01 Kick.wav", "02 Snare.wav"]),
            ChannelChoice(channels: [2, 3], takenBy: ["02 Snare.wav"]),
            ChannelChoice(channels: [3, 4], takenBy: []),
            ChannelChoice(channels: [4, 5], takenBy: []),
            ChannelChoice(channels: [5, 6], takenBy: []),
        ])
    }

    @Test("With no interface there are 32 channels, enough for an X32")
    func offlineLimit() {
        #expect(ChannelEditing.choices(for: "Click.wav", channelCount: 1, in: []).map(\.channels).last == [32])
        #expect(ChannelEditing.choices(for: "Keys.wav", channelCount: 2, in: []).map(\.channels).last == [31, 32])
    }

    @Test("Two files on one channel: both are flagged, by channel, and neither moves")
    func collisions() {
        let edited = [
            ChannelAssignment(file: "01 Kick.wav", channels: [1]),
            ChannelAssignment(file: "Keys.wav", channels: [3, 4]),
            ChannelAssignment(file: "Snare.wav", channels: [4]),
            ChannelAssignment(file: "Room.wav", channels: [1]),
            ChannelAssignment(file: "Click.wav", channels: []),
        ]
        #expect(ChannelEditing.collisions(edited) == [1: ["01 Kick.wav", "Room.wav"], 4: ["Keys.wav", "Snare.wav"]])
        #expect(ChannelEditing.collisions(assignments).isEmpty)
    }
}
