import HandSet
import PlayerLayout
import Testing

/// What the start notice lists, as the Mixer sheet writes channels: "• Channels 17-18, a stereo pair" is "17-18".
private func noticeChannels(_ note: String?) -> [String] {
    (note ?? "").split(separator: "\n").filter { $0.hasPrefix("• ") }.map { line in
        String(line.dropFirst(2)).replacing(#/^Channels? /#, with: "").replacing(", a stereo pair", with: "")
    }
}

private func sheetChannels(_ stems: [MixerSheet.Stem], outputs: Int?, previewMixing: Bool = false) -> [String] {
    MixerSheet(stems: stems, outputs: outputs, mixerSetUp: false, previewMixing: previewMixing).handSet.map(\.channels)
}

@Suite("The start notice and the Mixer sheet list the same USB returns to set by hand (#125)")
struct HandSetAgreementTests {
    @Test("A 2-channel Stem whose channels aren't side by side is not a pair")
    func notSideBySide() {
        let stems: [MixerSheet.Stem] = [.init(name: "Room", channels: [1, 3])]
        #expect(noticeChannels(HandSetReturns(stems: stems, outputs: 18, previewMixing: false).note)
            == sheetChannels(stems, outputs: 18))
    }

    @Test("A channel two Stems share is listed once")
    func sharedChannel() {
        let stems: [MixerSheet.Stem] = [.init(name: "Kick", channels: [2]), .init(name: "Kick Sub", channels: [2])]
        #expect(noticeChannels(HandSetReturns(stems: stems, outputs: 18, previewMixing: false).note)
            == sheetChannels(stems, outputs: 18))
        #expect(MixerSheet(stems: stems, outputs: 18, mixerSetUp: false, previewMixing: false).handSet.map(\.name)
            == ["Kick, Kick Sub"])
    }

    @Test("Channels past the outputs are left out")
    func pastTheOutputs() {
        let stems: [MixerSheet.Stem] = [.init(name: "Vox", channels: [1]), .init(name: "Keys", channels: [19, 20])]
        #expect(noticeChannels(HandSetReturns(stems: stems, outputs: 18, previewMixing: false).note)
            == sheetChannels(stems, outputs: 18))
    }

    @Test("Nothing on a phone's own output or in the preview")
    func phoneAndPreview() {
        let stems: [MixerSheet.Stem] = [.init(name: "Vox", channels: [1])]
        #expect(noticeChannels(HandSetReturns(stems: stems, outputs: 2, previewMixing: false).note) == sheetChannels(stems, outputs: 2))
        #expect(noticeChannels(HandSetReturns(stems: stems, outputs: 18, previewMixing: true).note)
            == sheetChannels(stems, outputs: 18, previewMixing: true))
    }
}
