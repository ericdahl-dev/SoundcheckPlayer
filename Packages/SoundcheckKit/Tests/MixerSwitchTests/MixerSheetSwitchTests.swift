#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

private let onPreamps = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) }), auxReturn: false)
private let flatTrims = USBReturnTrims(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, 0.0) }), auxReturn: 0)

/// A PendingSwitch as saved before #76, with no trims.
private struct PendingSwitchBefore76: Codable {
    var host: String
    var read: USBReturnRouting
    var change: USBReturnRouting
}

@MainActor
@Suite("The Mixer sheet: flip inputs AD/USB, set the USB trims to 0 dB, and Restore puts it all back (#76)")
struct MixerSheetSwitchTests {
    let store = MemoryStore()

    func session(_ mixer: FakeMixer, host: String? = "fake") -> SwitchSession {
        SwitchSession(host: host, store: store, pause: .zero) { _ in mixer }
    }

    @Test("Flipping one input to USB writes only that input, saved first with what was read")
    func flipOne() async {
        let mixer = FakeMixer(onPreamps)
        let sheet = session(mixer)
        #expect(await sheet.setSources(USBReturnRouting(channels: [5: true])) == .confirmed)
        var expected = onPreamps
        expected.channels[5] = true
        #expect(await mixer.state == expected)
        #expect(store.saved?.change == USBReturnRouting(channels: [5: true]))
        #expect(store.saved?.read.channels[5] == false)
    }

    @Test("All to USB puts channels 1-16 and the aux return on USB")
    func allToUSB() async {
        let mixer = FakeMixer(onPreamps)
        #expect(await session(mixer).setSources(MixerSwitch.allInputs(onUSB: true)) == .confirmed)
        #expect(await mixer.state == USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, true) }), auxReturn: true))
    }

    @Test("All to AD puts every input on its preamp, and Restore puts back the ones that were on USB")
    func allToAD() async {
        var original = onPreamps
        original.channels[2] = true
        original.auxReturn = true
        let mixer = FakeMixer(original)
        let sheet = session(mixer)
        #expect(await sheet.setSources(MixerSwitch.allInputs(onUSB: false)) == .confirmed)
        #expect(await mixer.state == onPreamps)
        #expect(sheet.pending?.change == USBReturnRouting(channels: [2: false], auxReturn: false), "only what changed")
        #expect(await sheet.restore() == .confirmed)
        #expect(await mixer.state == original)
    }

    @Test("Inputs already as wanted write nothing and leave nothing to restore")
    func nothingToFlip() async {
        let mixer = FakeMixer(onPreamps)
        let sheet = session(mixer)
        #expect(await sheet.setSources(MixerSwitch.allInputs(onUSB: false)) == .confirmed)
        #expect(await mixer.written.isEmpty)
        #expect(sheet.pending == nil)
    }

    @Test("Set all USB trims to 0 dB changes only the trims that aren't 0, and Restore puts them back")
    func zeroTrims() async {
        var trims = flatTrims
        trims.channels[1] = -6
        trims.channels[7] = 4.5
        trims.auxReturn = -18
        let mixer = FakeMixer(onPreamps, trims: trims)
        let sheet = session(mixer)
        #expect(await sheet.setAllUSBTrimsToZero() == .confirmed)
        #expect(await mixer.trims == flatTrims)
        #expect(await mixer.state == onPreamps, "no input was switched")
        #expect(store.saved?.trimChange == USBReturnTrims(channels: [1: 0, 7: 0], auxReturn: 0))
        #expect(await sheet.restore() == .confirmed)
        #expect(await mixer.trims == trims)
        #expect(sheet.pending == nil)
    }

    @Test("Nothing the sheet does writes anything but USB switches and USB trims: never AD gain")
    func neverADGain() async {
        var trims = flatTrims
        trims.channels[3] = 6
        let mixer = FakeMixer(onPreamps, trims: trims)
        let sheet = session(mixer)
        _ = await sheet.setSources(USBReturnRouting(channels: [1: true]))
        _ = await sheet.setSources(MixerSwitch.allInputs(onUSB: true))
        _ = await sheet.setSources(MixerSwitch.allInputs(onUSB: false))
        _ = await sheet.setAllUSBTrimsToZero()
        _ = await sheet.restore()
        let written = await mixer.written
        #expect(!written.isEmpty)
        #expect(Set(written).isSubset(of: ["rtnsw", "rtntrim"]), "wrote \(written)")
    }

    @Test("Restore after a Play switch and sheet changes puts back every source and trim as first read (#60)")
    func restoreAfterPlayAndSheet() async {
        var original = onPreamps
        original.channels[10] = true  // on USB before anything
        var trims = flatTrims
        trims.channels[1] = -6
        trims.channels[2] = 3
        let mixer = FakeMixer(original, trims: trims)
        let sheet = session(mixer)
        // Play switches 1-4 to USB.
        guard case .switchNeeded(let read, let change) = await sheet.plan(usbChannels: [1, 2, 3, 4]) else {
            Issue.record("expected a switch")
            return
        }
        #expect(await sheet.apply(PendingSwitch(host: "fake", read: read, change: change)) == .confirmed)
        // Then the sheet: channel 3 back to AD, 9 to USB, 10 to AD, and the trims to 0 dB.
        #expect(await sheet.setSources(USBReturnRouting(channels: [3: false, 9: true, 10: false])) == .confirmed)
        #expect(await sheet.setAllUSBTrimsToZero() == .confirmed)
        // And a second Play switch over some of the same inputs.
        guard case .switchNeeded(let read2, let change2) = await sheet.plan(usbChannels: [3, 4, 5]) else {
            Issue.record("expected a second switch")
            return
        }
        #expect(await sheet.apply(PendingSwitch(host: "fake", read: read2, change: change2)) == .confirmed)
        // A relaunch restores from the store.
        let next = session(mixer)
        #expect(await next.restore() == .confirmed)
        #expect(await mixer.state == original)
        #expect(await mixer.trims == trims)
        #expect(next.pending == nil && store.saved == nil)
    }

    @Test("A PendingSwitch saved before #76 still loads, with no trims to restore")
    func oldPendingLoads() throws {
        let old = PendingSwitchBefore76(host: "192.168.1.1", read: onPreamps, change: USBReturnRouting(channels: [1: true, 2: true]))
        let loaded = try JSONDecoder().decode(PendingSwitch.self, from: JSONEncoder().encode(old))
        #expect(loaded.host == "192.168.1.1" && loaded.read == onPreamps && loaded.change == old.change)
        #expect(loaded.readTrims.isEmpty && loaded.trimChange.isEmpty)
    }

    @Test("A PendingSwitch with trims survives a save and a load")
    func pendingWithTrimsRoundTrips() throws {
        let pending = PendingSwitch(host: "fake", read: onPreamps, change: USBReturnRouting(channels: [1: true]),
                                    readTrims: USBReturnTrims(channels: [1: -6]), trimChange: USBReturnTrims(channels: [1: 0]))
        #expect(try JSONDecoder().decode(PendingSwitch.self, from: JSONEncoder().encode(pending)) == pending)
    }

    @Test("A Mixer that doesn't answer: the sheet reports unreachable, and writes and saves nothing")
    func unreachable() async {
        let mixer = FakeMixer(onPreamps, trims: USBReturnTrims(channels: [1: -6]))
        await mixer.set(answers: false)
        let sheet = session(mixer)
        #expect(await sheet.setSources(USBReturnRouting(channels: [1: true])) == .unreachable)
        #expect(await sheet.setAllUSBTrimsToZero() == .unreachable)
        #expect(await mixer.written.isEmpty)
        #expect(sheet.pending == nil && store.saved == nil)
    }

    @Test("Writes that don't arrive are not confirmed, naming what's off, and stay pending for Restore")
    func notConfirmed() async {
        let mixer = FakeMixer(onPreamps, trims: USBReturnTrims(channels: [1: -6, 2: 0]))
        await mixer.set(dropsWrites: true)
        let sheet = session(mixer)
        #expect(await sheet.setSources(USBReturnRouting(channels: [4: true])) == .notConfirmed(USBReturnRouting(channels: [4: true])))
        #expect(await sheet.setAllUSBTrimsToZero() == .trimsNotConfirmed(USBReturnTrims(channels: [1: 0])))
        #expect(sheet.pending?.change == USBReturnRouting(channels: [4: true]))
        #expect(sheet.pending?.trimChange == USBReturnTrims(channels: [1: 0]))
    }

    @Test("With no Mixer set up, the sheet sends nothing")
    func notSetUp() async {
        let mixer = FakeMixer(onPreamps)
        let sheet = session(mixer, host: nil)
        #expect(await sheet.setSources(USBReturnRouting(channels: [1: true])) == nil)
        #expect(await sheet.setAllUSBTrimsToZero() == nil)
        #expect(await mixer.traffic == 0)
    }
}
#endif
