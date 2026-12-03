#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

private let take = URL(filePath: "/Shows/Gig/Take 1")
/// A Take on channels 1-12: twelve mono Stems.
private let twelveStems = (1...12).map { [$0] }

/// The app's flow and wording for an X32 or M32, on ShowKit's Input Switch module and its in-memory X32 (#121). The
/// sequence itself (plan, merge, the two tables, Restore) is tested in ShowKit. Not a real desk: not yet confirmed on
/// a real X32 or M32.
@MainActor
@Suite("An X32 or M32 switches in blocks of 8, only where the availability rule offers it (#104)")
struct X32SwitchTests {
    let store = InMemoryInputSwitchStore()
    let player = FakePlayer()

    func inputSwitch(_ mixer: InMemoryMixer, rule: Bool = true) -> InputSwitch {
        makeInputSwitch(mixer, store: store, blocks: rule)
    }

    // MARK: The rule off, as in the App Store build

    @Test("With the rule off, Play on an X32 starts at once, says why nothing was switched, and lists the returns to set by hand")
    func ruleOffPlays() async {
        let mixer = InMemoryMixer.x32()
        let flow = StartFlow(inputSwitch: inputSwitch(mixer, rule: false))
        await flow.play(take, stems: [[1], [2], [9, 10]], start: player.start(take))
        #expect(player.started == [take])
        #expect(flow.step == .playing(take, notice: """
            This mixer is an X32 or M32, and this app doesn't switch its inputs yet, so nothing was switched. On the mixer, set these to their USB return:
            • Channel 1
            • Channel 2
            • Channels 9-10, a stereo pair
            """))
        // A Mixer is set up, so no hand-set chip or Mixer sheet list carries this: the player screen says it (#124).
        #expect(flow.switchNotice(for: take)?.hasPrefix(SwitchWording.blocksNotOffered) == true)
        #expect(await mixer.writes.isEmpty)
        #expect(store.stored == nil, "nothing to restore")
    }

    @Test("With the rule off, an X32 whose inputs are on the card already plays with nothing to say")
    func ruleOffNothingToSwitch() async {
        let mixer = InMemoryMixer.x32(banks: [16, 17, 2, 3])
        let flow = StartFlow(inputSwitch: inputSwitch(mixer, rule: false))
        await flow.play(take, stems: twelveStems, start: player.start(take))
        #expect(player.started == [take])
        #expect(flow.step == .playing(take, notice: nil))
        #expect(await mixer.writes.isEmpty)
    }

    // MARK: The rule on

    @Test("On the device's own speaker (2 outputs or fewer), Play on an X32 asks nothing and sends nothing (#164)",
          arguments: [2, 1])
    func ownSpeaker(outputs: Int) async {
        let mixer = InMemoryMixer.x32()
        let flow = StartFlow(inputSwitch: inputSwitch(mixer))
        await flow.play(take, stems: twelveStems, outputs: outputs, start: player.start(take))
        #expect(player.started == [take])
        #expect(flow.step == .playing(take, notice: SwitchWording.ownSpeaker))
        #expect(await mixer.queries == 0)
        #expect(await mixer.writes.isEmpty)
        #expect(store.stored == nil)
    }

    @Test("Past 2 outputs, Play on an X32 still asks to switch its blocks, as before (#164)")
    func pastOwnSpeaker() async {
        let mixer = InMemoryMixer.x32()
        let flow = StartFlow(inputSwitch: inputSwitch(mixer))
        await flow.play(take, stems: twelveStems, outputs: 18, start: player.start(take))
        guard case .asking(_, let change) = flow.step else {
            Issue.record("the flow should ask first")
            return
        }
        #expect(SwitchWording.question(change) == "Switch Channels 1-16 to USB?")
        #expect(player.started.isEmpty)
        #expect(await mixer.writes.isEmpty)
    }

    @Test("The question names every input that will switch and says they go in blocks of 8")
    func asks() async {
        let mixer = InMemoryMixer.x32()
        let flow = StartFlow(inputSwitch: inputSwitch(mixer))
        await flow.play(take, stems: twelveStems, start: player.start(take))
        guard case .asking(_, let change) = flow.step else {
            Issue.record("the flow should ask first")
            return
        }
        #expect(SwitchWording.question(change) == "Switch Channels 1-16 to USB?")
        #expect(SwitchWording.detail(change) == "This mixer switches its inputs in blocks of 8. Every channel named here "
            + "switches, also the ones nothing plays on, and takes USB instead of its input until you press Restore. "
            + "Restore shows whenever playback is paused or stopped.")
        #expect(player.started.isEmpty)
        #expect(await mixer.writes.isEmpty)
    }

    @Test("An X-Air's question is worded as before")
    func asksXAir() {
        let change = USBReturnRouting(channels: [1: true, 2: true, 3: true, 4: true])
        #expect(SwitchWording.question(change) == "Switch Channels 1-4 to USB?")
        #expect(SwitchWording.detail(change) == "Those channels will play the Stems instead of their inputs until you press Restore. "
            + "Restore shows whenever playback is paused or stopped.")
    }

    @Test("Switch and play writes the two blocks and nothing else, and Restore puts back the banks that were read, not the defaults")
    func switchesAndRestores() async {
        let mixer = InMemoryMixer.x32(banks: [4, 5, 2, 3])   // a stage box on AES50 A for inputs 1-16
        let x32 = inputSwitch(mixer)
        let flow = StartFlow(inputSwitch: x32)
        await flow.play(take, stems: twelveStems, start: player.start(take))
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take, notice: nil))
        #expect(player.started == [take])
        #expect(await mixer.banks() == [16, 17, 2, 3])
        #expect(await mixer.blockWrites == [X32InputBlocks(table: .record, banks: [0: 16, 1: 17])])
        #expect(x32.pending?.change.summary == "Channels 1-16")
        #expect(x32.pending?.confirmedUSBChannels == Array(1...16) && x32.pending?.hasUnconfirmedUSB == false)

        #expect(await x32.restore() == .confirmed)
        #expect(await mixer.banks() == [4, 5, 2, 3])
        #expect(await mixer.blockWrites.last == X32InputBlocks(table: .record, banks: [0: 4, 1: 5]))
        #expect(x32.pending == nil && store.stored == nil)
    }

    @Test("A block that doesn't switch is named, playback still starts, and Restore is still offered")
    func partialSwitch() async {
        let mixer = InMemoryMixer.x32()
        await mixer.loseWrites(ofBlocks: [1])
        let x32 = inputSwitch(mixer)
        let flow = StartFlow(inputSwitch: x32)
        await flow.play(take, stems: twelveStems, start: player.start(take))
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take, notice: "Channels 9-16 didn't switch to USB. Check them on the mixer."))
        #expect(player.started == [take])
        #expect(x32.pending != nil)
        // Only the block that read back is said to be on USB (#124).
        #expect(x32.pending?.confirmedUSBChannels == Array(1...8))
        #expect(x32.pending?.hasUnconfirmedUSB == true)
        #expect(flow.switchNotice(for: take) == "Channels 9-16 didn't switch to USB. Check them on the mixer.")

        await mixer.answerAgain()
        #expect(await x32.restore() == .confirmed)
        #expect(await mixer.banks() == [0, 1, 2, 3])
    }

    @Test("An X32 that stops answering during the switch plays with a notice, and the switch stays pending")
    func switchLost() async {
        let mixer = InMemoryMixer.x32()
        let x32 = inputSwitch(mixer)
        let flow = StartFlow(inputSwitch: x32)
        await flow.play(take, stems: twelveStems, start: player.start(take))
        await mixer.stopAnswering()
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take, notice:
            "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer."))
        #expect(x32.pending != nil)
    }

    @Test("A Restore whose block doesn't go back is not confirmed, names the block, and stays pending")
    func restoreNotConfirmed() async {
        let mixer = InMemoryMixer.x32(banks: [4, 5, 2, 3])
        let x32 = inputSwitch(mixer)
        #expect(await switchInputs(Set(1...12), with: x32) == .confirmed)
        await mixer.loseWrites(ofBlocks: [1])
        guard case .notConfirmed(let off) = await x32.restore() else {
            Issue.record("a block that stays on the card is not confirmed")
            return
        }
        #expect(off.inputBlocks == X32InputBlocks(table: .record, banks: [1: 5]))
        #expect(Set(off.channels.keys) == Set(9...16))
        #expect(x32.pending != nil && x32.restoreProblem == .notConfirmed(off))
    }

    @Test("An X32 off the network: Restore is unreachable, and the switch stays pending")
    func restoreUnreachable() async {
        let mixer = InMemoryMixer.x32()
        let x32 = inputSwitch(mixer)
        #expect(await switchInputs([1], with: x32) == .confirmed)
        await mixer.stopAnswering()
        #expect(await x32.restore() == .unreachable(.noReply))
        #expect(x32.pending != nil)
    }

    // MARK: Two switches before a Restore

    @Test("A second switch in the desk's other table is refused, Play says to restore first, and the first Restore still works")
    func otherTableRefused() async {
        let mixer = InMemoryMixer.x32(banks: [4, 1, 2, 3])
        let x32 = inputSwitch(mixer)
        #expect(await switchInputs([1], with: x32) == .confirmed)
        let first = x32.pending
        let saved = store.stored
        let written = await mixer.writes.count

        await mixer.moveRecordPlaySwitch(to: .play)   // the Record/Play switch was moved on the desk
        let flow = StartFlow(inputSwitch: x32)
        await flow.play(take, stems: [[9]], start: player.start(take))
        guard case .asking(_, let change) = flow.step else {
            Issue.record("the Play table has block 9-16 on local inputs")
            return
        }
        #expect(change.inputBlocks?.table == .play)
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take, notice: "Inputs are still switched from before. Restore them first. Playing without switching inputs."))
        #expect(flow.switchNotice(for: take) == "Inputs are still switched from before. Restore them first. Playing without switching inputs.")
        #expect(x32.pending == first && store.stored == saved && first != nil, "the first switch is untouched")
        #expect(await mixer.writes.count == written, "nothing was sent")

        // The Restore writes the Record table back, but a read shows only the table in use, so with the desk still on
        // Play it can't be confirmed, and stays pending. Back on Record, it is confirmed.
        #expect(await x32.restore() != .confirmed)
        #expect(await mixer.banks(.record) == [4, 1, 2, 3])
        #expect(await mixer.banks(.play) == [0, 1, 2, 3], "the Play table was never written")
        #expect(x32.pending == first)
        await mixer.moveRecordPlaySwitch(to: .record)
        #expect(await x32.restore() == .confirmed)
        #expect(x32.pending == nil)
    }

    // MARK: The Mixer sheet

    @Test("The Mixer sheet can't set one input on an X32, nor all of them: it says why, and nothing is saved or sent")
    func sheetRefused() async {
        let mixer = InMemoryMixer.x32()
        let x32 = inputSwitch(mixer)
        let one = await x32.setSources(USBReturnRouting(channels: [3: true]))
        let all = await x32.setAllSources(onUSB: true)
        #expect(one == .blocksOnly && all == .blocksOnly)
        #expect(SwitchWording.inputsProblem(one, host: "fake") == "This mixer switches its inputs in blocks of 8, when you press Play. "
            + "They can't be set one by one here, and it has no USB trims to set.")
        #expect(await mixer.writes.isEmpty)
        #expect(store.stored == nil)
    }
}
#endif
