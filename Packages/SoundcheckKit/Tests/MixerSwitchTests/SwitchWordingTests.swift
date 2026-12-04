#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

private let again = " didn't go back. Check the mixer, then press Restore again."

@MainActor
@Suite("What the app says when a Restore or a Mixer sheet change isn't confirmed: it names the inputs (#134)")
struct SwitchWordingTests {
    let store = InMemoryInputSwitchStore()

    func session(_ mixer: any InputSwitchMixer) -> InputSwitch {
        makeInputSwitch(mixer, store: store, blocks: true)
    }

    func problem(_ inputSwitch: InputSwitch) -> String? {
        SwitchWording.restoreProblem(inputSwitch.restoreProblem, host: "fake")
    }

    // MARK: An X-Air

    @Test("A Restore of which nothing went back names every input, though each was to go off USB")
    func nothingWentBack() async {
        let mixer = InMemoryMixer.xAir()
        let xAir = session(mixer)
        #expect(await switchInputs([1, 2, 3, 4, 17, 18], with: xAir) == .confirmed)
        await mixer.loseWrites()
        _ = await xAir.restore()
        #expect(problem(xAir) == "Channels 1-4 and the aux return" + again)
    }

    @Test("A Restore of which some went back names only the inputs that didn't")
    func someWentBack() async {
        let mixer = InMemoryMixer.xAir()
        let xAir = session(mixer)
        #expect(await switchInputs([1, 2, 3, 4, 17, 18], with: xAir) == .confirmed)
        // Channels 1-2 and the aux return reach the Mixer; the rest of the Restore is lost.
        await mixer.setUSBReturns(USBReturnRouting(channels: [1: false, 2: false], auxReturn: false))
        await mixer.loseWrites()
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
        let mixer = InMemoryMixer.xAir()
        let xAir = session(mixer)
        #expect(await switchInputs([1], with: xAir) == .confirmed)
        #expect(await xAir.restore() == .confirmed)
        #expect(problem(xAir) == nil)
        #expect(SwitchWording.restoreProblem(.confirmed, host: "fake") == nil)
    }

    @Test("A Mixer that doesn't answer the Restore is named by its address; trims that didn't go back by their channels")
    func otherProblems() {
        #expect(SwitchWording.restoreProblem(.unreachable(.noReply), host: "192.168.1.1")
                == "Couldn't reach the mixer at 192.168.1.1. Join its network, then press Restore again.")
        #expect(SwitchWording.restoreProblem(.trimsNotConfirmed(USBReturnTrims(channels: [1: -6, 7: 0], auxReturn: 0)), host: "fake")
                == "The USB trims on channels 1, 7 and the aux return" + again)
    }

    // MARK: An X32 or M32, by blocks of 8

    @Test("An X32 Restore of which nothing went back names the inputs of every block")
    func x32NothingWentBack() async {
        let mixer = InMemoryMixer.x32(banks: [4, 5, 2, 3])
        let x32 = session(mixer)
        #expect(await switchInputs(Set(1...12), with: x32) == .confirmed)
        await mixer.loseWrites(ofBlocks: [0, 1])
        _ = await x32.restore()
        #expect(problem(x32) == "Channels 1-16" + again)
    }

    @Test("An X32 Restore of which one block went back names the 8 inputs of the block that didn't")
    func x32SomeWentBack() async {
        let mixer = InMemoryMixer.x32(banks: [4, 5, 2, 3])
        let x32 = session(mixer)
        #expect(await switchInputs(Set(1...12), with: x32) == .confirmed)
        await mixer.loseWrites(ofBlocks: [1])
        _ = await x32.restore()
        #expect(problem(x32) == "Channels 9-16" + again)
    }

    @Test("An X32 block that went back to the wrong bank is named, though none of its inputs is on the card")
    func x32WrongBank() async {
        // Inputs 1-16 were switched from AES50 A (banks 4 and 5).
        #expect(await switchInputs(Set(1...12), with: session(InMemoryMixer.x32(banks: [4, 5, 2, 3]))) == .confirmed)
        // By the next launch, block 9-16 was put on local inputs by hand, and its write is lost.
        let mixer = InMemoryMixer.x32(banks: [16, 1, 2, 3])
        await mixer.loseWrites(ofBlocks: [1])
        let later = session(mixer)
        _ = await later.restore()
        #expect(problem(later) == "Channels 9-16" + again)
    }

    @Test("A block named only by its number still names its 8 inputs")
    func x32BlockAlone() {
        let off = USBReturnRouting(inputBlocks: X32InputBlocks(table: .record, banks: [2: 2]))
        #expect(SwitchWording.restoreProblem(.notConfirmed(off), host: "fake") == "Channels 17-24" + again)
    }

    @Test("An X32 Restore that all went back has nothing to say")
    func x32AllWentBack() async {
        let mixer = InMemoryMixer.x32(banks: [4, 5, 2, 3])
        let x32 = session(mixer)
        #expect(await switchInputs(Set(1...12), with: x32) == .confirmed)
        #expect(await x32.restore() == .confirmed)
        #expect(problem(x32) == nil)
    }

    // MARK: The Mixer sheet

    @Test("The Mixer sheet's All to AD that doesn't arrive names the inputs still on USB, not \"Nothing\"")
    func sheetToAD() async {
        let mixer = InMemoryMixer.xAir(sources: USBReturnRouting(channels: [1: true, 2: true, 3: false], auxReturn: true))
        await mixer.loseWrites()
        let result = await session(mixer).setSources(USBReturnRouting(channels: [1: false, 2: false, 3: false], auxReturn: false))
        #expect(SwitchWording.inputsProblem(result, host: "fake") == "Channels 1-2 and the aux return didn't switch. Check them on the mixer.")
    }

    @Test("The Mixer sheet's other results are worded as before; a confirmed change has nothing to say")
    func sheetOthers() {
        #expect(SwitchWording.inputsProblem(.notConfirmed(USBReturnRouting(channels: [4: true])), host: "fake")
                == "Channel 4 didn't switch. Check them on the mixer.")
        #expect(SwitchWording.inputsProblem(.trimsNotConfirmed(USBReturnTrims(channels: [1: 0])), host: "fake")
                == "The USB trims on channel 1 didn't change. Check them on the mixer.")
        #expect(SwitchWording.inputsProblem(.unreachable(.noReply), host: "10.0.0.2")
                == "Couldn't reach the mixer at 10.0.0.2. Join its network, then try again.")
        #expect(SwitchWording.inputsProblem(.otherMixerPending("10.0.0.1"), host: "10.0.0.2") == SwitchWording.otherMixerNote("10.0.0.1"))
        #expect(SwitchWording.inputsProblem(.restoreFirst, host: "fake") == SwitchWording.restoreFirst)
        #expect(SwitchWording.inputsProblem(.blocksOnly, host: "fake") == SwitchWording.blocksOnly)
        #expect(SwitchWording.inputsProblem(.confirmed, host: "fake") == nil)
        #expect(SwitchWording.inputsProblem(nil, host: "fake") == nil)
    }
}
#endif
