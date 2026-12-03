import Playback
import Testing

@testable import PlayerLayout

private let folderLanes = MeterLanes.lanes(stems: [
    .init(name: "Drums", usbChannels: [1, 2]), .init(name: "Percussion 1", usbChannels: [3, 4]),
    .init(name: "Maracas", usbChannels: [5]), .init(name: "Synth", usbChannels: [8]),
], outputs: 7)

/// The Scarlett Folder of 13 Stems (docs/screenshots/67/c-preview-folder-iphone-dark.png), as the band names them.
let scarlettNames = ["Drums", "Percussion 1", "Percussion 2", "Cymbals", "Maracas", "Cabasa", "Bass 1", "Bass 2", "Piano 1",
                     "Piano 2", "Elec Piano Pad", "Synth", "Strings"]

@Suite("The band of names under a Folder of Stems' lanes (#67)")
struct LaneNameBandTests {
    @Test("Shown for a Folder of Stems with names; a Take keeps ShowKit's chips")
    func shows() {
        #expect(LaneNameBand.shows(isFolder: true, lanes: folderLanes))
        #expect(!LaneNameBand.shows(isFolder: false, lanes: folderLanes))
        #expect(!LaneNameBand.shows(isFolder: true, lanes: MeterLanes.lanes(stems: [], outputs: 2)))
    }

    @Test("One name per stereo pair, centered on both lanes; a won't-play Stem's name is dimmed")
    func labels() {
        #expect(LaneNameBand.labels(folderLanes) == [
            .init(name: "Drums", firstChannel: 1, laneCount: 2, dimmed: false),
            .init(name: "Percussion 1", firstChannel: 3, laneCount: 2, dimmed: false),
            .init(name: "Maracas", firstChannel: 5, laneCount: 1, dimmed: false),
            .init(name: "Synth", firstChannel: 8, laneCount: 1, dimmed: true),
        ])
    }

    @Test("Names run up the lane at min(13, lane width − 1) pt")
    func pointSize() {
        #expect(LaneNameBand.pointSize(laneWidth: 18) == 13)
        #expect(LaneNameBand.pointSize(laneWidth: 9.6) == 8.6)
    }

    @Test("The band is 64 to 110 pt tall, as tall as the longest name needs")
    func height() {
        #expect(LaneNameBand.height(names: ["Bass"], pointSize: 13) == 64)
        #expect(LaneNameBand.height(names: ["Elec Piano Pad and Strings Ensemble"], pointSize: 13) == 110)
        let middle = LaneNameBand.height(names: ["Percussion 1"], pointSize: 13)
        #expect(middle > 64 && middle < 110)
    }

    @Test("The Scarlett Folder's band at 12 pt (22 lanes on an iPhone) is no taller than the mockup's 96 pt")
    func scarlettBand() {
        #expect(LaneNameBand.height(names: scarlettNames, pointSize: 12) <= 96)
    }

    @Test("Every name hangs from the band's top, just under the numbers, so a short one still touches its lane")
    func hangsFromTop() {
        #expect(LaneNameBand.nameRoom(bandHeight: 96) == 0...92)
        #expect(LaneNameBand.nameRoom(bandHeight: 64) == 0...60)
    }
}
