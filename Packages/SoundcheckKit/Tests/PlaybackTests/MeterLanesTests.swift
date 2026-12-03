import Testing

@testable import Playback

@Suite("Meter lanes on the player screen (#25)")
struct MeterLanesTests {
    @Test("A lane for every channel up to the last one with a Stem, labeled with the Stem's name")
    func lanesAndLabels() {
        let lanes = MeterLanes.lanes(stems: [.init(name: "Kick", usbChannels: [1]), .init(name: "Vox", usbChannels: [3])], outputs: 18)
        #expect(lanes.map(\.channel) == [1, 2, 3], "up to channel 3, not the interface's 18")
        #expect(lanes.map(\.name) == ["Kick", nil, "Vox"])
    }

    @Test("A channel with no Stem is empty (dimmed); one with a Stem plays")
    func empty() {
        let lanes = MeterLanes.lanes(stems: [.init(name: "Kick", usbChannels: [1]), .init(name: "Vox", usbChannels: [4])], outputs: 18)
        #expect(lanes.map(\.kind) == [.playing, .empty, .empty, .playing])
    }

    @Test("A Stem past the interface's outputs is unplayable; an empty channel there stays empty")
    func unplayable() {
        let lanes = MeterLanes.lanes(stems: [.init(name: "Kick", usbChannels: [1]), .init(name: "Bass", usbChannels: [4])], outputs: 2)
        #expect(lanes.map(\.kind) == [.playing, .empty, .empty, .unplayable])
    }

    @Test("Before the interface is known, nothing is marked unplayable")
    func outputsUnknown() {
        let lanes = MeterLanes.lanes(stems: [.init(name: "Bass", usbChannels: [20])], outputs: nil)
        #expect(lanes.last?.kind == .playing)
    }

    @Test("A stereo Stem is a linked pair, left then right, both with its name")
    func stereoPair() {
        let lanes = MeterLanes.lanes(stems: [.init(name: "Kick", usbChannels: [1]), .init(name: "Overheads", usbChannels: [2, 3])], outputs: 18)
        #expect(lanes.map(\.pair) == [nil, .left, .right])
        #expect(lanes.map(\.name) == ["Kick", "Overheads", "Overheads"])
    }

    @Test("A two-channel Stem on channels that aren't next to each other isn't drawn linked")
    func splitPair() {
        let lanes = MeterLanes.lanes(stems: [.init(name: "Room", usbChannels: [1, 3])], outputs: 18)
        #expect(lanes.map(\.pair) == [nil, nil, nil])
        #expect(lanes.map(\.name) == ["Room", nil, "Room"])
    }

    @Test("Half of a pair past the outputs: that half is unplayable")
    func pairAcrossTheLastOutput() {
        let lanes = MeterLanes.lanes(stems: [.init(name: "Stereo", usbChannels: [2, 3])], outputs: 2)
        #expect(lanes.map(\.kind) == [.empty, .playing, .unplayable])
    }

    @Test("In the preview mix (#65), every Stem's lane is in the mix, past the outputs too; empty channels stay empty")
    func previewInMix() {
        let lanes = MeterLanes.lanes(stems: [.init(name: "Drums", usbChannels: [1, 2]), .init(name: "Synth", usbChannels: [22])],
                                     outputs: 2, previewMix: true)
        let expected: [MeterLane.Kind] = [.inMix, .inMix] + Array(repeating: MeterLane.Kind.empty, count: 19) + [.inMix]
        #expect(lanes.map(\.kind) == expected)
        #expect(lanes.prefix(2).map(\.pair) == [MeterLane.Pair.left, .right], "still a linked pair")
    }

    @Test("No Stems, no lanes")
    func none() {
        #expect(MeterLanes.lanes(stems: [], outputs: 18).isEmpty)
    }
}
