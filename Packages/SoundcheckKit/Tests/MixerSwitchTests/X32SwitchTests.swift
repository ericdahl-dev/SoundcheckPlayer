#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

/// An X32 or M32 stand-in (#104): its two tables of input blocks, read and written the way ShowKit's X32 driver does
/// it. It takes only the blocks a write lists, in the table the write names, and ignores a write with no blocks. It can
/// lose the writes of some blocks, or stop answering. Not a real desk: not yet confirmed on a real X32 or M32.
actor FakeX32: USBReturnControl {
    /// The table the desk's inputs take now (its Record/Play switch).
    var live: X32InputBlocks.Table
    var tables: [X32InputBlocks.Table: [Int: Int]]
    var answers = true
    /// Blocks whose writes never arrive.
    var lostBlocks: Set<Int> = []
    /// Every write sent, in order.
    private(set) var writes: [USBReturnRouting] = []
    private(set) var reads = 0

    init(_ banks: [Int] = [0, 1, 2, 3], live: X32InputBlocks.Table = .record) {
        self.live = live
        let other: X32InputBlocks.Table = live == .record ? .play : .record
        tables = [live: Self.blocks(banks), other: Self.blocks([0, 1, 2, 3])]
    }

    static func blocks(_ banks: [Int]) -> [Int: Int] {
        Dictionary(uniqueKeysWithValues: banks.enumerated().map { ($0.offset, $0.element) })
    }

    static func routing(_ banks: [Int], table: X32InputBlocks.Table = .record) -> USBReturnRouting {
        let blocks = X32InputBlocks(table: table, banks: Self.blocks(banks))
        return USBReturnRouting(channels: blocks.inputsOnUSB, inputBlocks: blocks)
    }

    /// The banks of `table`, in block order.
    func banks(_ table: X32InputBlocks.Table = .record) -> [Int] {
        (0..<4).map { tables[table]?[$0] ?? -1 }
    }

    func set(answers: Bool = true, lostBlocks: Set<Int> = [], live: X32InputBlocks.Table? = nil) {
        self.answers = answers
        self.lostBlocks = lostBlocks
        if let live { self.live = live }
    }

    func usbReturns() async throws(MixerLinkProblem) -> USBReturnRouting {
        reads += 1
        guard answers else { throw .noReply(host: "fake") }
        let blocks = X32InputBlocks(table: live, banks: tables[live] ?? [:])
        return USBReturnRouting(channels: blocks.inputsOnUSB, inputBlocks: blocks)
    }

    func setUSBReturns(_ routing: USBReturnRouting) async {
        writes.append(routing)
        guard let blocks = routing.inputBlocks else { return }
        for (block, bank) in blocks.banks where !lostBlocks.contains(block) { tables[blocks.table]?[block] = bank }
    }
}

private let take = URL(filePath: "/Shows/Gig/Take 1")
/// A Take on channels 1-12: twelve mono Stems.
private let twelveStems = (1...12).map { [$0] }
private let oneToSixteen = Dictionary(uniqueKeysWithValues: (1...16).map { ($0, true) })

@MainActor
@Suite("An X32 or M32 switches in blocks of 8, only where the availability rule offers it (#104)")
struct X32SwitchTests {
    let store = MemoryStore()
    let player = FakePlayer()

    func session(_ mixer: any USBReturnControl, rule: Bool = true) -> SwitchSession {
        let session = SwitchSession(host: "fake", store: store, pause: .zero) { _ in mixer }
        session.switchesBlocks = rule
        return session
    }

    // MARK: The rule off, as in the App Store build

    @Test("A session the app hasn't told otherwise doesn't switch an X32")
    func offByDefault() async {
        let mixer = FakeX32()
        let untouched = SwitchSession(host: "fake", store: store, pause: .zero) { _ in mixer }
        #expect(await untouched.plan(usbChannels: Set(1...12)) == .blocksNotOffered)
        #expect(await mixer.writes.isEmpty)
    }

    @Test("With the rule off, an X32 is read but never switched, and nothing is saved")
    func ruleOffPlans() async {
        let mixer = FakeX32()
        #expect(await session(mixer, rule: false).plan(usbChannels: Set(1...12)) == .blocksNotOffered)
        #expect(await mixer.reads == 1)
        #expect(await mixer.writes.isEmpty)
        #expect(store.saved == nil)
    }

    @Test("With the rule off, Play on an X32 starts at once, says why nothing was switched, and lists the returns to set by hand")
    func ruleOffPlays() async {
        let mixer = FakeX32()
        let flow = StartFlow(session: session(mixer, rule: false))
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
        #expect(store.saved == nil, "nothing to restore")
    }

    @Test("With the rule off, an X32 whose inputs are on the card already plays with nothing to say")
    func ruleOffNothingToSwitch() async {
        let mixer = FakeX32([16, 17, 2, 3])
        #expect(await session(mixer, rule: false).plan(usbChannels: Set(1...12)) == .nothingToSwitch)
    }

    @Test("With the rule off, an X-Air is planned and switched exactly as before")
    func ruleOffXAir() async {
        let onPreamps = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) }), auxReturn: false)
        let mixer = FakeMixer(onPreamps)
        let xAir = session(mixer, rule: false)
        let change = USBReturnRouting(channels: [1: true, 2: true])
        #expect(await xAir.plan(usbChannels: [1, 2]) == .switchNeeded(read: onPreamps, change: change))
        #expect(await xAir.apply(PendingSwitch(host: "fake", read: onPreamps, change: change)) == .confirmed)
        #expect(await xAir.restore() == .confirmed)
        #expect(await mixer.state == onPreamps)
    }

    @Test("A Restore is never held back by the rule: a switch made while it was on is put back after it goes off")
    func restoreIgnoresRule() async {
        let mixer = FakeX32([4, 5, 2, 3])
        let read = FakeX32.routing([4, 5, 2, 3])
        let on = session(mixer)
        #expect(await on.apply(PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: Set(1...12)))) == .confirmed)
        let off = session(mixer, rule: false)   // a later build, where it is not offered
        #expect(off.pending != nil)
        #expect(await off.restore() == .confirmed)
        #expect(await mixer.banks() == [4, 5, 2, 3])
    }

    // MARK: The rule on

    @Test("Playing on channels 1-12 plans a switch of inputs 1-16: two whole blocks")
    func plansBlocks() async {
        let mixer = FakeX32()
        let read = FakeX32.routing([0, 1, 2, 3])
        let change = USBReturnRouting(channels: oneToSixteen, inputBlocks: X32InputBlocks(table: .record, banks: [0: 16, 1: 17]))
        #expect(await session(mixer).plan(usbChannels: Set(1...12)) == .switchNeeded(read: read, change: change))
        #expect(await mixer.writes.isEmpty, "nothing is written before the operator agrees")
    }

    @Test("On the device's own speaker (2 outputs or fewer), Play on an X32 asks nothing and sends nothing (#164)",
          arguments: [2, 1])
    func ownSpeaker(outputs: Int) async {
        let mixer = FakeX32()
        let flow = StartFlow(session: session(mixer))
        await flow.play(take, stems: twelveStems, outputs: outputs, start: player.start(take))
        #expect(player.started == [take])
        #expect(flow.step == .playing(take, notice: SwitchWording.ownSpeaker))
        #expect(await mixer.reads == 0)
        #expect(await mixer.writes.isEmpty)
        #expect(store.saved == nil)
    }

    @Test("Past 2 outputs, Play on an X32 still asks to switch its blocks, as before (#164)")
    func pastOwnSpeaker() async {
        let mixer = FakeX32()
        let flow = StartFlow(session: session(mixer))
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
        let mixer = FakeX32()
        let flow = StartFlow(session: session(mixer))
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
        let mixer = FakeX32([4, 5, 2, 3])   // a stage box on AES50 A for inputs 1-16
        let x32 = session(mixer)
        let flow = StartFlow(session: x32)
        await flow.play(take, stems: twelveStems, start: player.start(take))
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take, notice: nil))
        #expect(player.started == [take])
        #expect(await mixer.banks() == [16, 17, 2, 3])
        #expect(await mixer.writes.map(\.inputBlocks) == [X32InputBlocks(table: .record, banks: [0: 16, 1: 17])])
        #expect(x32.pending?.change.summary == "Channels 1-16")
        #expect(x32.pending?.confirmedUSBChannels == Array(1...16) && x32.pending?.hasUnconfirmedUSB == false)

        #expect(await x32.restore() == .confirmed)
        #expect(await mixer.banks() == [4, 5, 2, 3])
        #expect(await mixer.writes.last?.inputBlocks == X32InputBlocks(table: .record, banks: [0: 4, 1: 5]))
        #expect(x32.pending == nil && store.saved == nil)
    }

    @Test("A block that doesn't switch is named, playback still starts, and Restore is still offered")
    func partialSwitch() async {
        let mixer = FakeX32()
        await mixer.set(lostBlocks: [1])
        let x32 = session(mixer)
        let flow = StartFlow(session: x32)
        await flow.play(take, stems: twelveStems, start: player.start(take))
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take, notice: "Channels 9-16 didn't switch to USB. Check them on the mixer."))
        #expect(player.started == [take])
        #expect(x32.pending != nil)
        // Only the block that read back is said to be on USB (#124).
        #expect(x32.pending?.confirmedUSBChannels == Array(1...8))
        #expect(x32.pending?.hasUnconfirmedUSB == true)
        #expect(flow.switchNotice(for: take) == "Channels 9-16 didn't switch to USB. Check them on the mixer.")

        await mixer.set()
        #expect(await x32.restore() == .confirmed)
        #expect(await mixer.banks() == [0, 1, 2, 3])
    }

    @Test("An X32 that stops answering during the switch plays with a notice, and the switch stays pending")
    func switchLost() async {
        let mixer = FakeX32()
        let x32 = session(mixer)
        let flow = StartFlow(session: x32)
        await flow.play(take, stems: twelveStems, start: player.start(take))
        await mixer.set(answers: false)
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take, notice:
            "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer."))
        #expect(x32.pending != nil)
    }

    @Test("A Restore whose block doesn't go back is not confirmed, names the block, and stays pending")
    func restoreNotConfirmed() async {
        let mixer = FakeX32([4, 5, 2, 3])
        let read = FakeX32.routing([4, 5, 2, 3])
        let x32 = session(mixer)
        _ = await x32.apply(PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: Set(1...12))))
        await mixer.set(lostBlocks: [1])
        guard case .notConfirmed(let off) = await x32.restore() else {
            Issue.record("a block that stays on the card is not confirmed")
            return
        }
        #expect(off.inputBlocks == X32InputBlocks(table: .record, banks: [1: 5]))
        #expect(Set(off.channels.keys) == Set(9...16))
        #expect(x32.pending != nil && x32.restoreProblem == .notConfirmed(off))
    }

    @Test("A Restore that reaches the wrong bank is not confirmed, though no input is on the card any more")
    func restoreWrongBank() async {
        let read = FakeX32.routing([4, 5, 2, 3])
        let pending = PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: Set(1...12)))
        let mixer = FakeX32([16, 1, 2, 3])   // block 9-16 was put on local inputs by hand, and its write is lost
        await mixer.set(lostBlocks: [1])
        #expect(await MixerSwitch.restore(pending, to: mixer, pause: .zero) != .confirmed)
    }

    @Test("An X32 off the network: Restore is unreachable, and the switch stays pending")
    func restoreUnreachable() async {
        let mixer = FakeX32()
        let read = FakeX32.routing([0, 1, 2, 3])
        let x32 = session(mixer)
        _ = await x32.apply(PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: [1])))
        await mixer.set(answers: false)
        #expect(await x32.restore() == .unreachable)
        #expect(x32.pending != nil)
    }

    // MARK: Two switches before a Restore

    @Test("Two switches before a Restore: one Restore puts every block back as it was before the first")
    func secondSwitchMerges() async {
        let mixer = FakeX32([4, 5, 6, 3])
        let x32 = session(mixer)
        for channels in [Set(1...8), Set(1...20)] {
            guard case .switchNeeded(let read, let change) = await x32.plan(usbChannels: channels) else {
                Issue.record("each Take needs a block switched")
                return
            }
            #expect(await x32.apply(PendingSwitch(host: "fake", read: read, change: change)) == .confirmed)
        }
        #expect(await mixer.banks() == [16, 17, 18, 3])
        #expect(x32.pending?.change.inputBlocks == X32InputBlocks(table: .record, banks: [0: 16, 1: 17, 2: 18]))
        #expect(x32.pending?.read.inputBlocks?.banks[0] == 4, "block 1-8 keeps its first read, not the card")
        #expect(store.saved == x32.pending)

        #expect(await x32.restore() == .confirmed)
        #expect(await mixer.banks() == [4, 5, 6, 3])
    }

    @Test("A second switch in the desk's other table is refused: nothing is saved or sent, and the first Restore still works")
    func otherTableRefused() async {
        let mixer = FakeX32([4, 1, 2, 3])
        let x32 = session(mixer)
        let read = FakeX32.routing([4, 1, 2, 3])
        let first = PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: [1]))
        #expect(await x32.apply(first) == .confirmed)
        let written = await mixer.writes.count

        await mixer.set(live: .play)   // the Record/Play switch was moved on the desk
        guard case .switchNeeded(let playRead, let playChange) = await x32.plan(usbChannels: [9]) else {
            Issue.record("the Play table has block 9-16 on local inputs")
            return
        }
        #expect(playChange.inputBlocks?.table == .play)
        #expect(await x32.apply(PendingSwitch(host: "fake", read: playRead, change: playChange)) == .restoreFirst)
        #expect(x32.pending == first && store.saved == first, "the first switch is untouched")
        #expect(await mixer.writes.count == written, "nothing was sent")

        let flow = StartFlow(session: x32)
        await flow.play(take, stems: [[9]], start: player.start(take))
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take, notice: "Inputs are still switched from before. Restore them first. Playing without switching inputs."))
        #expect(flow.switchNotice(for: take) == "Inputs are still switched from before. Restore them first. Playing without switching inputs.")

        // The Restore writes the Record table back, but a read shows only the table in use, so with the desk still on
        // Play it can't be confirmed, and stays pending. Back on Record, it is confirmed.
        #expect(await x32.restore() != .confirmed)
        #expect(await mixer.banks(.record) == [4, 1, 2, 3])
        #expect(await mixer.banks(.play) == [0, 1, 2, 3], "the Play table was never written")
        #expect(x32.pending == first)
        await mixer.set(live: .record)
        #expect(await x32.restore() == .confirmed)
        #expect(x32.pending == nil)
    }

    @Test("A switch with blocks is never merged into a pending one without, nor the other way round")
    func shapesNotMerged() async {
        let onPreamps = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) }), auxReturn: false)
        let xAirShaped = PendingSwitch(host: "fake", read: onPreamps, change: USBReturnRouting(channels: [1: true]))
        let read = FakeX32.routing([0, 1, 2, 3])
        let blocks = PendingSwitch(host: "fake", read: read, change: read.switchingOn(usbChannels: [1]))

        let afterXAir = SwitchSession(host: "fake", store: MemoryStore(xAirShaped), pause: .zero) { _ in FakeX32() }
        afterXAir.switchesBlocks = true
        #expect(await afterXAir.apply(blocks) == .restoreFirst)
        #expect(afterXAir.pending == xAirShaped)

        let afterBlocks = SwitchSession(host: "fake", store: MemoryStore(blocks), pause: .zero) { _ in FakeX32() }
        #expect(await afterBlocks.apply(xAirShaped) == .restoreFirst)
        #expect(afterBlocks.pending == blocks)
    }

    // MARK: The Mixer sheet

    @Test("The Mixer sheet can't set one input on an X32: it is refused, and nothing is saved or sent")
    func sheetRefused() async {
        let mixer = FakeX32()
        let x32 = session(mixer)
        #expect(await x32.setSources(USBReturnRouting(channels: [3: true])) == .blocksOnly)
        #expect(await x32.setSources(MixerSwitch.allInputs(onUSB: true)) == .blocksOnly)
        #expect(await mixer.writes.isEmpty)
        #expect(store.saved == nil)
    }

    @Test("A pending X32 switch saved by this version loads again at the next launch, blocks and all")
    func survivesReload() throws {
        let read = FakeX32.routing([4, 5, 2, 3])
        let pending = PendingSwitch(host: "10.0.0.5", read: read, change: read.switchingOn(usbChannels: Set(1...12)))
        #expect(try JSONDecoder().decode(PendingSwitch.self, from: JSONEncoder().encode(pending)) == pending)
    }
}
#endif
