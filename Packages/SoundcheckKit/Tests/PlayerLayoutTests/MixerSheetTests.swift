import Testing

@testable import PlayerLayout

/// The Scarlett folder's channels, as in panel d2.
private let scarlett: [MixerSheet.Stem] = [
    .init(name: "Drums", channels: [1, 2]), .init(name: "Percussion 1", channels: [3, 4]), .init(name: "Maracas", channels: [5]),
    .init(name: "Cabasa", channels: [6]), .init(name: "Bass 1", channels: [7]), .init(name: "Bass 2", channels: [8]),
    .init(name: "Percussion 2", channels: [9, 10]), .init(name: "Cymbals", channels: [11, 12]),
    .init(name: "Strings", channels: [13, 14]), .init(name: "Piano 1", channels: [15, 16]), .init(name: "Piano 2", channels: [17, 18]),
    .init(name: "Elec Piano Pad", channels: [19, 20]), .init(name: "Synth", channels: [21, 22]),
]

@Suite("The Mixer sheet's contents (#65, #67)")
struct MixerSheetTests {
    @Test("No Mixer on 18 outputs: what to set to USB by hand, by channel, and what won't play (panel d2)")
    func handSet() {
        let sheet = MixerSheet(stems: scarlett, outputs: 18, mixerSetUp: false, previewMixing: false)
        #expect(sheet.handSet.map { "\($0.channels) \($0.name)" } == [
            "1-2 Drums", "3-4 Percussion 1", "5 Maracas", "6 Cabasa", "7 Bass 1", "8 Bass 2", "9-10 Percussion 2",
            "11-12 Cymbals", "13-14 Strings", "15-16 Piano 1", "17-18 Piano 2",
        ])
        #expect(sheet.wontPlay == .init(channels: "19-22", names: ["Elec Piano Pad", "Synth"]))
    }

    @Test("Nothing to set by hand on a phone's own output, in the preview, or with a Mixer set up")
    func noHandSet() {
        #expect(MixerSheet(stems: scarlett, outputs: 2, mixerSetUp: false, previewMixing: false).handSet.isEmpty)
        #expect(MixerSheet(stems: scarlett, outputs: 2, mixerSetUp: false, previewMixing: true).handSet.isEmpty)
        #expect(MixerSheet(stems: scarlett, outputs: 18, mixerSetUp: true, previewMixing: false).handSet.isEmpty)
    }

    @Test("Nothing won't play in the preview, or before the interface is known, or when every Stem fits")
    func noWontPlay() {
        #expect(MixerSheet(stems: scarlett, outputs: 2, mixerSetUp: false, previewMixing: true).wontPlay == nil)
        #expect(MixerSheet(stems: scarlett, outputs: nil, mixerSetUp: false, previewMixing: false).wontPlay == nil)
        #expect(MixerSheet(stems: scarlett, outputs: 32, mixerSetUp: false, previewMixing: false).wontPlay == nil)
    }
}
