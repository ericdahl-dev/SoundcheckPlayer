#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

/// The Mixer sheet's changes are ShowKit's Input Switch module's now (#121), and tested there. This one promise of the
/// sheet (#76) has no test of its own in ShowKit, so it stays here, on the module's in-memory X-Air.
@MainActor
@Suite("The Mixer sheet (#76), on the Input Switch module")
struct MixerSheetTests {
    @Test("Nothing the sheet does writes anything but USB switches and USB trims: never AD gain")
    func neverADGain() async throws {
        var trims = USBReturnTrims()
        trims.channels[3] = 6
        let mixer = InMemoryMixer.xAir(trims: trims)
        let sheet = makeInputSwitch(mixer)
        #expect(await sheet.setSources(USBReturnRouting(channels: [1: true])) == .confirmed)
        #expect(await sheet.setAllSources(onUSB: true) == .confirmed)
        #expect(await sheet.setAllSources(onUSB: false) == .confirmed)
        #expect(await sheet.setAllUSBTrimsToZero() == .confirmed)
        #expect(await sheet.restore() == .confirmed)
        // The module's seam to a Mixer has two writes, inputs and USB trims, and the in-memory Mixer notes each one
        // sent. Every write here is one of the two, and each lists only inputs 1-16, the aux return, or their trims.
        let writes = await mixer.writes
        #expect(!writes.isEmpty)
        for write in writes {
            switch write {
            case .sources(let routing): #expect(routing.inputBlocks == nil && Set(routing.channels.keys).isSubset(of: Set(1...16)))
            case .trims(let trims): #expect(Set(trims.channels.keys).isSubset(of: Set(1...16)))
            }
        }
        // And all of it is back as it was.
        #expect(try await mixer.usbReturns() == InputSwitchCapabilities.xAir.allInputs(onUSB: false))
        #expect(try await mixer.usbTrims().channels[3] == 6)
    }
}
#endif
