#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

private let onPreamps = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) }), auxReturn: false)
private let again = " didn't go back. Check the mixer, then press Restore again."

@MainActor
@Suite("What the app says when a Restore or a Mixer sheet change isn't confirmed: it names the inputs (#134)")
struct SwitchWordingTests {
    let store = MemoryStore()

    func session(_ mixer: any USBReturnControl) -> SwitchSession {
        let session = SwitchSession(host: "fake", store: store, pause: .zero) { _ in mixer }
        session.switchesBlocks = true
        return session
    }

    func problem(_ session: SwitchSession) -> String? {
        SwitchWording.restoreProblem(session.restoreProblem, host: "fake")
    }

    // MARK: An X-Air

    @Test("A Restore of which nothing went back names every input, though each was to go off USB")
    func nothingWentBack() async {
        let mixer = FakeMixer(onPreamps)
        let xAir = session(mixer)
        let change = USBReturnRouting(channels: [1: true, 2: true, 3: true, 4: true], auxReturn: true)
        #expect(await xAir.apply(PendingSwitch(host: "fake", read: onPreamps, change: change)) == .confirmed)
        await mixer.set(dropsWrites: true)
        _ = await xAir.restore()
        #expect(problem(xAir) == "Channels 1-4 and the aux return" + again)
    }

    @Test("A Restore of which some went back names only the inputs that didn't")
    func someWentBack() async {
        let mixer = FakeMixer(onPreamps)
        let xAir = session(mixer)
        let change = USBReturnRouting(channels: [1: true, 2: true, 3: true, 4: true], auxReturn: true)
        _ = await xAir.apply(PendingSwitch(host: "fake", read: onPreamps, change: change))
        // Channels 1-2 and the aux return reach the Mixer; the rest of the Restore is lost.
        await mixer.setUSBReturns(USBReturnRouting(channels: [1: false, 2: false], auxReturn: false))
        await mixer.set(dropsWrites: true)
        _ = await xAir.restore()
        #expect(problem(xAir) == "Channels 3-4" + again)
    }

    @Test("One input that didn't go back is named alone; so is the aux return")
    func oneInput() {
        #expect(SwitchWording.restoreProblem(.notConfirmed(USBReturnRouting(channels: [7: false])), host: "fake") == "Channel 7" + again)
        #expect(SwitchWording.restoreProblem(.notConfirmed(USBReturnRouting(auxReturn: false)), host: "fake") == "The aux return" + again)
    }

    @Test("A Restore that all went back has nothing to say")
    func allWentBack() async {
        let mixer = FakeMixer(onPreamps)
        let xAir = session(mixer)
        _ = await xAir.apply(PendingSwitch(host: "fake", read: onPreamps, change: USBReturnRouting(channels: [1: true])))
        #expect(await xAir.restore() == .confirmed)
        #expect(problem(xAir) == nil)
        #expect(SwitchWording.restoreProblem(.confirmed, host: "fake") == nil)
    }

    @Test("A Mixer that doesn't answer the Restore is named by its address; trims that didn't go back by their channels")
    func otherProblems() {
        #expect(SwitchWording.restoreProblem(.unreachable, host: "192.168.1.1")
                == "Couldn't reach the mixer at 192.168.1.1. Join its network, then press Restore again.")
        #expect(SwitchWording.restoreProblem(.trimsNotConfirmed(USBReturnTrims(channels: [1: -6, 7: 0], auxReturn: 0)), host: "fake")
                == "The USB trims on channels 1, 7 and the aux return" + again)
    }

    // MARK: Forgetting a switch (#165)

    @Test("The question before forgetting a switch names the inputs that won't be put back")
    func forgetNamesInputs() {
        let change = USBReturnRouting(channels: [1: true, 2: true, 3: true, 4: true], auxReturn: true)
        #expect(SwitchWording.forgetDetail(PendingSwitch(host: "fake", read: onPreamps, change: change))
                == "SoundcheckPlayer won't put back channels 1-4 and the aux return. Check the mixer first: nothing is sent to it.")
    }

    @Test("Forgetting names the USB trims the Mixer sheet changed, alone or after the inputs")
    func forgetNamesTrims() {
        let trims = USBReturnTrims(channels: [1: 0, 7: 0])
        #expect(SwitchWording.forgetDetail(PendingSwitch(host: "fake", read: USBReturnRouting(), change: USBReturnRouting(), trimChange: trims))
                == "SoundcheckPlayer won't put back the USB trims on channels 1 and 7. Check the mixer first: nothing is sent to it.")
        let one = USBReturnRouting(channels: [2: true])
        #expect(SwitchWording.forgetDetail(PendingSwitch(host: "fake", read: onPreamps, change: one, trimChange: trims))
                == "SoundcheckPlayer won't put back channel 2, or the USB trims on channels 1 and 7. Check the mixer first: nothing is sent to it.")
    }

    @Test("Forgetting an X32 switch names every input of its blocks")
    func forgetNamesBlocks() {
        let read = FakeX32.routing([4, 5, 2, 3])
        let pending = PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: Set(1...12)))
        #expect(SwitchWording.forgetDetail(pending)
                == "SoundcheckPlayer won't put back channels 1-16. Check the mixer first: nothing is sent to it.")
    }

    // MARK: An X32 or M32, by blocks of 8

    @Test("An X32 Restore of which nothing went back names the inputs of every block")
    func x32NothingWentBack() async {
        let mixer = FakeX32([4, 5, 2, 3])
        let read = FakeX32.routing([4, 5, 2, 3])
        let x32 = session(mixer)
        _ = await x32.apply(PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: Set(1...12))))
        await mixer.set(lostBlocks: [0, 1])
        _ = await x32.restore()
        #expect(problem(x32) == "Channels 1-16" + again)
    }

    @Test("An X32 Restore of which one block went back names the 8 inputs of the block that didn't")
    func x32SomeWentBack() async {
        let mixer = FakeX32([4, 5, 2, 3])
        let read = FakeX32.routing([4, 5, 2, 3])
        let x32 = session(mixer)
        _ = await x32.apply(PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: Set(1...12))))
        await mixer.set(lostBlocks: [1])
        _ = await x32.restore()
        #expect(problem(x32) == "Channels 9-16" + again)
    }

    @Test("An X32 block that went back to the wrong bank is named, though none of its inputs is on the card")
    func x32WrongBank() async {
        let read = FakeX32.routing([4, 5, 2, 3])
        let pending = PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: Set(1...12)))
        let mixer = FakeX32([16, 1, 2, 3])   // block 9-16 was put on local inputs by hand, and its write is lost
        await mixer.set(lostBlocks: [1])
        let result = await MixerSwitch.restore(pending, to: mixer, pause: .zero)
        #expect(SwitchWording.restoreProblem(result, host: "fake") == "Channels 9-16" + again)
    }

    @Test("A block named only by its number still names its 8 inputs")
    func x32BlockAlone() {
        let off = USBReturnRouting(inputBlocks: X32InputBlocks(table: .record, banks: [2: 2]))
        #expect(SwitchWording.restoreProblem(.notConfirmed(off), host: "fake") == "Channels 17-24" + again)
    }

    @Test("An X32 Restore that all went back has nothing to say")
    func x32AllWentBack() async {
        let mixer = FakeX32([4, 5, 2, 3])
        let read = FakeX32.routing([4, 5, 2, 3])
        let x32 = session(mixer)
        _ = await x32.apply(PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: Set(1...12))))
        #expect(await x32.restore() == .confirmed)
        #expect(problem(x32) == nil)
    }

    // MARK: The Mixer sheet

    @Test("The Mixer sheet's All to AD that doesn't arrive names the inputs still on USB, not \"Nothing\"")
    func sheetToAD() async {
        let mixer = FakeMixer(USBReturnRouting(channels: [1: true, 2: true, 3: false], auxReturn: true))
        await mixer.set(dropsWrites: true)
        let result = await session(mixer).setSources(USBReturnRouting(channels: [1: false, 2: false, 3: false], auxReturn: false))
        #expect(SwitchWording.inputsProblem(result, host: "fake") == "Channels 1-2 and the aux return didn't switch. Check them on the mixer.")
    }

    @Test("The Mixer sheet's other results are worded as before; a confirmed change has nothing to say")
    func sheetOthers() {
        #expect(SwitchWording.inputsProblem(.notConfirmed(USBReturnRouting(channels: [4: true])), host: "fake")
                == "Channel 4 didn't switch. Check them on the mixer.")
        #expect(SwitchWording.inputsProblem(.trimsNotConfirmed(USBReturnTrims(channels: [1: 0])), host: "fake")
                == "The USB trims on channel 1 didn't change. Check them on the mixer.")
        #expect(SwitchWording.inputsProblem(.unreachable, host: "10.0.0.2")
                == "Couldn't reach the mixer at 10.0.0.2. Join its network, then try again.")
        #expect(SwitchWording.inputsProblem(.otherMixerPending("10.0.0.1"), host: "10.0.0.2") == SwitchSession.otherMixerNote("10.0.0.1"))
        #expect(SwitchWording.inputsProblem(.restoreFirst, host: "fake") == SwitchWording.restoreFirst)
        #expect(SwitchWording.inputsProblem(.blocksOnly, host: "fake") == SwitchWording.blocksOnly)
        #expect(SwitchWording.inputsProblem(.confirmed, host: "fake") == nil)
        #expect(SwitchWording.inputsProblem(nil, host: "fake") == nil)
    }
}
#endif
