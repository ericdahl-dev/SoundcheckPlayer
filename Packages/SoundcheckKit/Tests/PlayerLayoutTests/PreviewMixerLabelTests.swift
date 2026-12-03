import Testing

@testable import PlayerLayout

/// The Mixer chip in a Debug screenshot (docs/app-store/screenshots): a mixer simulator on the Mac answers at
/// 127.0.0.1, and `-previewMixerLabel` shows a LAN address there instead, as the other frames do.
@Suite("Preview Mixer label")
struct PreviewMixerLabelTests {
    @Test func showsTheAddressWhenNoLabelIsAsked() {
        #expect(PreviewMixerLabel.label(address: "192.168.1.146", asked: nil) == "192.168.1.146")
    }

    @Test func showsTheLabelAskedForInsteadOfTheAddress() {
        #expect(PreviewMixerLabel.label(address: "127.0.0.1", asked: "192.168.1.20") == "192.168.1.20")
    }

    @Test func noMixerStaysNoMixerWhateverIsAsked() {
        #expect(PreviewMixerLabel.label(address: "", asked: "192.168.1.20") == nil)
    }

    @Test func aBlankLabelShowsTheAddress() {
        #expect(PreviewMixerLabel.label(address: "127.0.0.1", asked: " ") == "127.0.0.1")
    }
}
