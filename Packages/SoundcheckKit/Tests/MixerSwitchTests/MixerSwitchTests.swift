#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

/// An X-Air stand-in: holds which inputs take USB and their USB trims, can drop writes (the phone off the Mixer's
/// Wi-Fi: UDP goes nowhere and says nothing) or stop answering reads. Its preamp (AD) gains have no setter here, and
/// `written` lists every kind of write it gets, so a test can show nothing else was sent (#76).
actor FakeMixer: USBReturnControl, USBTrimControl {
    var state: USBReturnRouting
    var trims: USBReturnTrims
    var dropsWrites = false
    var answers = true
    /// Writes that arrive only after this many reads, like a Mixer slow to apply them.
    var lagReads = 0
    private var lagged: USBReturnRouting?
    /// Reads and writes sent to this Mixer.
    private(set) var traffic = 0
    /// Each write's kind, in order: "rtnsw" for a USB switch, "rtntrim" for a USB trim.
    private(set) var written: [String] = []

    init(_ state: USBReturnRouting, trims: USBReturnTrims = USBReturnTrims()) {
        self.state = state
        self.trims = trims
    }

    func set(dropsWrites: Bool = false, answers: Bool = true, lagReads: Int = 0) {
        self.dropsWrites = dropsWrites
        self.answers = answers
        self.lagReads = lagReads
    }

    func usbReturns() async throws(MixerLinkProblem) -> USBReturnRouting {
        traffic += 1
        guard answers else { throw .noReply(host: "fake") }
        if lagReads > 0 { lagReads -= 1 } else if let lagged { write(lagged); self.lagged = nil }
        return state
    }

    func setUSBReturns(_ routing: USBReturnRouting) async {
        traffic += 1
        written.append("rtnsw")
        guard !dropsWrites else { return }
        if lagReads > 0 { lagged = routing } else { write(routing) }
    }

    func usbTrims() async throws(MixerLinkProblem) -> USBReturnTrims {
        traffic += 1
        guard answers else { throw .noReply(host: "fake") }
        return trims
    }

    func setUSBTrims(_ new: USBReturnTrims) async {
        traffic += 1
        written.append("rtntrim")
        guard !dropsWrites else { return }
        for (channel, db) in new.channels { trims.channels[channel] = db }
        if let aux = new.auxReturn { trims.auxReturn = aux }
    }

    private func write(_ routing: USBReturnRouting) {
        for (channel, on) in routing.channels { state.channels[channel] = on }
        if let aux = routing.auxReturn { state.auxReturn = aux }
    }
}

/// The pending-switch store in memory, standing in for UserDefaults.
@MainActor
final class MemoryStore: PendingSwitchStore {
    var saved: PendingSwitch?
    init(_ saved: PendingSwitch? = nil) { self.saved = saved }
    func load() -> PendingSwitch? { saved }
    func save(_ pending: PendingSwitch) { saved = pending }
    func clear() { saved = nil }
}

/// A Mixer that the app "crashes" on at the first write: it records what a new session, started from the same store
/// at that moment, would offer to restore, and the write never arrives.
actor CrashOnWrite: USBReturnControl {
    let store: MemoryStore
    var nextSessionPending: PendingSwitch?
    init(store: MemoryStore) { self.store = store }

    func usbReturns() async throws(MixerLinkProblem) -> USBReturnRouting { allOnPreamps }
    func setUSBReturns(_ routing: USBReturnRouting) async {
        let store = store
        nextSessionPending = await MainActor.run {
            SwitchSession(host: "fake", store: store, pause: .zero) { _ in FakeMixer(allOnPreamps) }.pending
        }
    }
}

/// A PendingSwitch as saved before #124, with nothing about what the Mixer confirmed.
private struct Before124: Codable {
    var host: String
    var read: USBReturnRouting
    var change: USBReturnRouting
}

private let allOnPreamps = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) }), auxReturn: false)
private let switchOneToFour = USBReturnRouting(channels: [1: true, 2: true, 3: true, 4: true])

@Suite("Confirming the Mixer's USB switch by reading it back (#8)")
struct MixerSwitchTests {
    @Test("Mismatches are the wanted inputs that read back otherwise")
    func mismatches() {
        let readBack = USBReturnRouting(channels: [1: true, 2: false, 3: true, 4: false, 5: true], auxReturn: false)
        let wanted = USBReturnRouting(channels: [1: true, 2: true, 4: true], auxReturn: true)
        #expect(MixerSwitch.mismatches(wanted: wanted, readBack: readBack)
                == USBReturnRouting(channels: [2: true, 4: true], auxReturn: true))
        #expect(MixerSwitch.mismatches(wanted: switchOneToFour, readBack: USBReturnRouting(channels: [1: true, 2: true, 3: true, 4: true])).isEmpty)
    }

    @Test("An X32 block that reads back as another bank is a mismatch, though neither bank is the card (#104)")
    func blockMismatches() {
        // Restored to AES50 A (4, 5), but the desk reads back local inputs on 9-16: every input is off USB either way.
        let offUSB = Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) })
        let wanted = USBReturnRouting(channels: offUSB, inputBlocks: X32InputBlocks(table: .record, banks: [0: 4, 1: 5]))
        let readBack = USBReturnRouting(channels: offUSB, inputBlocks: X32InputBlocks(table: .record, banks: [0: 4, 1: 1, 2: 2, 3: 3]))
        let off = MixerSwitch.mismatches(wanted: wanted, readBack: readBack)
        #expect(off.inputBlocks == X32InputBlocks(table: .record, banks: [1: 5]))
        #expect(off.summary == "Nothing", "no input is wanted on USB, so the summary names none")
        #expect(Set(off.channels.keys) == Set(9...16))
        #expect(MixerSwitch.mismatches(wanted: wanted, readBack: USBReturnRouting(channels: offUSB, inputBlocks: wanted.inputBlocks)).isEmpty)
    }

    @Test("A switch that reaches the Mixer is confirmed")
    func switchConfirmed() async {
        let mixer = FakeMixer(allOnPreamps)
        #expect(await MixerSwitch.apply(switchOneToFour, to: mixer, pause: .zero) == .confirmed)
        #expect(await mixer.state.channels[3] == true)
    }

    @Test("A switch whose writes are lost is not confirmed, and says which inputs")
    func switchLost() async {
        let mixer = FakeMixer(allOnPreamps)
        await mixer.set(dropsWrites: true)
        #expect(await MixerSwitch.apply(switchOneToFour, to: mixer, pause: .zero) == .notConfirmed(switchOneToFour))
    }

    @Test("A Mixer slow to apply a write is confirmed on a later read")
    func switchSlow() async {
        let mixer = FakeMixer(allOnPreamps)
        await mixer.set(lagReads: 1)
        #expect(await MixerSwitch.apply(switchOneToFour, to: mixer, attempts: 3, pause: .zero) == .confirmed)
    }

    @Test("A restore that reaches the Mixer puts back exactly what was read, and is confirmed")
    func restoreConfirmed() async {
        var read = allOnPreamps
        read.channels[2] = true  // channel 2 was on USB already, before the switch
        let mixer = FakeMixer(read)
        let change = read.switchingOn(usbChannels: [1, 2, 3])
        #expect(await MixerSwitch.apply(change, to: mixer, pause: .zero) == .confirmed)
        let pending = PendingSwitch(host: "fake", read: read, change: change)
        #expect(await MixerSwitch.restore(pending, to: mixer, pause: .zero) == .confirmed)
        let after = await mixer.state
        #expect(after.channels[1] == false && after.channels[2] == true && after.channels[3] == false)
    }

    @Test("Off the Mixer's network, a restore is unreachable, never confirmed (UX review, 2026-12-02)")
    func restoreOffNetwork() async {
        let mixer = FakeMixer(allOnPreamps)
        _ = await MixerSwitch.apply(switchOneToFour, to: mixer, pause: .zero)
        await mixer.set(dropsWrites: true, answers: false)
        let pending = PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)
        #expect(await MixerSwitch.restore(pending, to: mixer, pause: .zero) == .unreachable)
        #expect(await mixer.state.channels[1] == true, "the inputs are still on USB")
    }

    @Test("A restore whose writes are lost but whose Mixer answers names the inputs still on USB")
    func restoreLost() async {
        let mixer = FakeMixer(allOnPreamps)
        _ = await MixerSwitch.apply(switchOneToFour, to: mixer, pause: .zero)
        await mixer.set(dropsWrites: true)
        let pending = PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)
        #expect(await MixerSwitch.restore(pending, to: mixer, pause: .zero)
                == .notConfirmed(USBReturnRouting(channels: [1: false, 2: false, 3: false, 4: false])))
    }
}

@MainActor
@Suite("The switch session: plan, apply, restore and forget, with the pending switch saved (#34)")
struct SwitchSessionTests {
    let store = MemoryStore()

    func session(_ mixer: FakeMixer, host: String? = "fake") -> SwitchSession {
        SwitchSession(host: host, store: store, pause: .zero) { _ in mixer }
    }

    @Test("With no Mixer address, plan reports not set up and sends nothing")
    func notSetUp() async {
        let mixer = FakeMixer(allOnPreamps)
        #expect(await session(mixer, host: nil).plan(usbChannels: [1, 2]) == .notSetUp)
        #expect(await mixer.traffic == 0)
    }

    @Test("With no Mixer address, the hand-set list follows the Stems, pairs included, and nothing is sent (#9)")
    func handSetWhenNotSetUp() async {
        let mixer = FakeMixer(allOnPreamps)
        let notSetUp = session(mixer, host: nil)
        let stems = [[1], [2], [17, 18]]
        #expect(await notSetUp.plan(usbChannels: Set(stems.flatMap { $0 })) == .notSetUp)
        #expect(notSetUp.handSetReturns(stems: stems)?.lines
            == ["Channel 1", "Channel 2", "Channels 17-18, a stereo pair"])
        #expect(await mixer.traffic == 0)
    }

    @Test("With a Mixer set up, there's no hand-set list: Mixer Link switches")
    func noHandSetWhenSetUp() async {
        let mixer = FakeMixer(allOnPreamps)
        #expect(session(mixer).handSetReturns(stems: [[1]]) == nil)
        #expect(await mixer.traffic == 0)
    }

    @Test("A Mixer that doesn't answer plans as unreachable")
    func planUnreachable() async {
        let mixer = FakeMixer(allOnPreamps)
        await mixer.set(answers: false)
        #expect(await session(mixer).plan(usbChannels: [1]) == .unreachable)
    }

    @Test("Inputs already on USB need nothing switched")
    func planNothing() async {
        #expect(await session(FakeMixer(switchOneToFour)).plan(usbChannels: [1, 2]) == .nothingToSwitch)
    }

    @Test("Inputs on their preamps plan a switch: what was read and what changes")
    func planSwitch() async {
        #expect(await session(FakeMixer(allOnPreamps)).plan(usbChannels: [1, 2, 3, 4])
                == .switchNeeded(read: allOnPreamps, change: switchOneToFour))
    }

    @Test("The pending switch is saved before any write: a crash before the write still offers the restore")
    func savedBeforeWrite() async {
        let pending = PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)
        let mixer = CrashOnWrite(store: store)
        let session = SwitchSession(host: "fake", store: store, pause: .zero) { _ in mixer }
        _ = await session.apply(pending)
        // Saved with none of it confirmed yet (#124): after such a crash, nothing is said to be on USB.
        var saved = pending
        saved.unconfirmed = switchOneToFour
        #expect(await mixer.nextSessionPending == saved)
        #expect(await mixer.nextSessionPending?.confirmedUSBChannels == [])
    }

    // MARK: What the Mixer confirmed, for the routing chip (#124)

    @Test("A confirmed switch names its channels as on USB, the aux return as USB 17-18")
    func confirmedChannels() async {
        let mixer = FakeMixer(allOnPreamps)
        let first = session(mixer)
        let change = USBReturnRouting(channels: [1: true, 2: true], auxReturn: true)
        #expect(await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: change)) == .confirmed)
        #expect(first.pending?.confirmedUSBChannels == [1, 2, 17, 18])
        #expect(first.pending?.hasUnconfirmedUSB == false)
        #expect(session(mixer).pending?.confirmedUSBChannels == [1, 2, 17, 18], "and at the next launch")
    }

    @Test("A switch whose writes are lost claims nothing on USB, in this session and the next, and is still there to restore")
    func lostWritesClaimNothing() async {
        let mixer = FakeMixer(allOnPreamps)
        await mixer.set(dropsWrites: true)
        let first = session(mixer)
        let pending = PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)
        #expect(await first.apply(pending) == .notConfirmed(switchOneToFour))
        #expect(first.pending?.confirmedUSBChannels == [])
        #expect(first.pending?.hasUnconfirmedUSB == true)
        #expect(first.pending?.change == switchOneToFour && store.saved == first.pending)
        #expect(session(mixer).pending?.confirmedUSBChannels == [])
    }

    @Test("A Mixer that stops answering during the switch confirms nothing")
    func unreachableClaimsNothing() async {
        let mixer = FakeMixer(allOnPreamps)
        await mixer.set(dropsWrites: true, answers: false)
        let first = session(mixer)
        #expect(await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)) == .unreachable)
        #expect(first.pending?.confirmedUSBChannels == [])
        #expect(first.pending?.hasUnconfirmedUSB == true)
    }

    @Test("A second switch the Mixer confirms names only its own channels; the first, never confirmed, stays out")
    func secondSwitchConfirmed() async {
        let mixer = FakeMixer(allOnPreamps)
        await mixer.set(dropsWrites: true)
        let first = session(mixer)
        _ = await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour))
        await mixer.set()
        let more = USBReturnRouting(channels: [5: true, 6: true])
        #expect(await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: more)) == .confirmed)
        #expect(first.pending?.confirmedUSBChannels == [5, 6])
        #expect(first.pending?.hasUnconfirmedUSB == true)
        #expect(store.saved == first.pending)
    }

    @Test("Switching again the inputs that didn't confirm, and confirming them, names them")
    func retryConfirms() async {
        let mixer = FakeMixer(allOnPreamps)
        await mixer.set(dropsWrites: true)
        let first = session(mixer)
        _ = await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour))
        await mixer.set()
        #expect(await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)) == .confirmed)
        #expect(first.pending?.confirmedUSBChannels == [1, 2, 3, 4])
        #expect(first.pending?.hasUnconfirmedUSB == false)
    }

    @Test("A pending switch saved before #124 loads as it was shown then: its channels on USB")
    func savedBefore124() throws {
        let old = Before124(host: "fake", read: allOnPreamps, change: switchOneToFour)
        let loaded = try JSONDecoder().decode(PendingSwitch.self, from: JSONEncoder().encode(old))
        #expect(loaded.confirmedUSBChannels == [1, 2, 3, 4] && !loaded.hasUnconfirmedUSB)
    }

    @Test("A confirmed switch stays pending until it's restored, in this session and the next")
    func applyConfirmed() async {
        let mixer = FakeMixer(allOnPreamps)
        let pending = PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)
        let first = session(mixer)
        #expect(await first.apply(pending) == .confirmed)
        #expect(first.pending == pending)
        #expect(session(mixer).pending == pending)
    }

    @Test("A restore that reads back as it was clears the pending switch")
    func restoreConfirmed() async {
        let mixer = FakeMixer(allOnPreamps)
        let first = session(mixer)
        _ = await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour))
        #expect(await first.restore() == .confirmed)
        #expect(first.pending == nil && first.restoreProblem == nil)
        #expect(session(mixer).pending == nil)
        #expect(await mixer.state.channels[1] == false)
    }

    @Test("Off the Mixer's network, a restore keeps the pending switch, with the reason")
    func restoreUnreachable() async {
        let mixer = FakeMixer(allOnPreamps)
        let first = session(mixer)
        let pending = PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)
        _ = await first.apply(pending)
        await mixer.set(dropsWrites: true, answers: false)
        #expect(await first.restore() == .unreachable)
        #expect(first.pending == pending && first.restoreProblem == .unreachable)
        #expect(session(mixer).pending == pending)
    }

    @Test("A restore that doesn't read back keeps the pending switch and names the inputs")
    func restoreNotConfirmed() async {
        let mixer = FakeMixer(allOnPreamps)
        let first = session(mixer)
        let pending = PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)
        _ = await first.apply(pending)
        await mixer.set(dropsWrites: true)
        let off = SwitchResult.notConfirmed(USBReturnRouting(channels: [1: false, 2: false, 3: false, 4: false]))
        #expect(await first.restore() == off)
        #expect(first.pending == pending && first.restoreProblem == off)
    }

    @Test("A new switch clears the last restore's problem, so an old error doesn't linger on the banner (#36)")
    func applyClearsRestoreProblem() async {
        let mixer = FakeMixer(allOnPreamps)
        let first = session(mixer)
        _ = await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour))
        await mixer.set(dropsWrites: true, answers: false)
        #expect(await first.restore() == .unreachable)
        await mixer.set()
        #expect(await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)) == .confirmed)
        #expect(first.restoreProblem == nil)
    }

    /// Plans a switch for `usbChannels` and applies it, as "Switch and play" does.
    func switchFor(_ usbChannels: Set<Int>, in session: SwitchSession) async {
        guard case .switchNeeded(let read, let change) = await session.plan(usbChannels: usbChannels) else {
            Issue.record("expected a switch for \(usbChannels.sorted())")
            return
        }
        #expect(await session.apply(PendingSwitch(host: "fake", read: read, change: change)) == .confirmed)
    }

    @Test("Two switches before a restore: one Restore puts every input back as it was before the first (#60)")
    func secondSwitchMerges() async {
        var original = allOnPreamps
        original.channels[3] = true  // channel 3 was on USB already, before the first switch
        let mixer = FakeMixer(original)
        let first = session(mixer)
        await switchFor(Set(1...8), in: first)
        await switchFor(Set(1...12), in: first)
        #expect(await first.restore() == .confirmed)
        let after = await mixer.state
        for channel in 1...12 { #expect(after.channels[channel] == original.channels[channel], "channel \(channel)") }
        #expect(after.channels[3] == true)
        #expect(first.pending == nil)
    }

    @Test("Switching the same inputs twice keeps the pending switch's original read (#60)")
    func sameSwitchTwice() async {
        let mixer = FakeMixer(allOnPreamps)
        let first = session(mixer)
        _ = await first.apply(PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour))
        let onUSB = await mixer.state
        _ = await first.apply(PendingSwitch(host: "fake", read: onUSB, change: switchOneToFour))
        #expect(first.pending == PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour))
    }

    @Test("The aux return is merged the same way: one Restore puts it back on its preamp (#60)")
    func auxReturnMerges() async {
        let mixer = FakeMixer(allOnPreamps)
        let first = session(mixer)
        await switchFor([17, 18], in: first)
        await switchFor([1, 2, 17, 18], in: first)
        #expect(await first.restore() == .confirmed)
        #expect(await mixer.state == allOnPreamps)
    }

    @Test("The merged pending switch survives a reload from the store, and restores from there (#60)")
    func mergedSurvivesReload() async {
        let mixer = FakeMixer(allOnPreamps)
        let first = session(mixer)
        await switchFor(Set(1...8), in: first)
        await switchFor(Set(1...12), in: first)
        let next = session(mixer)
        #expect(next.pending?.change.channels.keys.sorted() == Array(1...12))
        #expect(await next.restore() == .confirmed)
        #expect(await mixer.state == allOnPreamps)
    }

    @Test("A switch to a different Mixer while a restore is pending is refused, never merged under the first host; the first Mixer's restore still puts its inputs back (#64)")
    func otherHostNotMerged() async {
        let mixerA = FakeMixer(allOnPreamps)
        let mixerB = FakeMixer(allOnPreamps)
        let session = SwitchSession(host: "10.0.0.1", store: store, pause: .zero) { $0 == "10.0.0.1" ? mixerA : mixerB }
        let first = PendingSwitch(host: "10.0.0.1", read: allOnPreamps, change: switchOneToFour)
        #expect(await session.apply(first) == .confirmed)
        session.host = "10.0.0.2"
        #expect(await session.plan(usbChannels: [5, 6]) == .otherMixerPending("10.0.0.1"), "plan says so, sending nothing")
        let second = PendingSwitch(host: "10.0.0.2", read: allOnPreamps, change: USBReturnRouting(channels: [5: true, 6: true]))
        #expect(await session.apply(second) == .otherMixerPending("10.0.0.1"))
        #expect(session.pending == first && store.saved == first, "the first host's pending switch is untouched")
        #expect(await mixerB.traffic == 0, "nothing goes to the second Mixer")
        #expect(await session.restore() == .confirmed)
        #expect(await mixerA.state == allOnPreamps, "the first Mixer's inputs are back")
        #expect(session.pending == nil)
        guard case .switchNeeded = await session.plan(usbChannels: [5, 6]) else {
            Issue.record("once restored, the second Mixer switches as usual")
            return
        }
    }

    @Test("The Mixer sheet's changes on a different Mixer are refused the same way while a restore is pending (#64)")
    func otherHostSheetRefused() async {
        let mixerA = FakeMixer(allOnPreamps)
        let mixerB = FakeMixer(allOnPreamps, trims: USBReturnTrims(channels: [1: -6]))
        let session = SwitchSession(host: "10.0.0.1", store: store, pause: .zero) { $0 == "10.0.0.1" ? mixerA : mixerB }
        let first = PendingSwitch(host: "10.0.0.1", read: allOnPreamps, change: switchOneToFour)
        _ = await session.apply(first)
        session.host = "10.0.0.2"
        #expect(await session.setSources(USBReturnRouting(channels: [7: true])) == .otherMixerPending("10.0.0.1"))
        #expect(await session.setAllUSBTrimsToZero() == .otherMixerPending("10.0.0.1"))
        #expect(await mixerB.written.isEmpty && session.pending == first)
    }

    @Test("Forget clears the pending switch and sends nothing")
    func forget() async {
        let mixer = FakeMixer(switchOneToFour)
        store.saved = PendingSwitch(host: "fake", read: allOnPreamps, change: switchOneToFour)
        let first = session(mixer)
        first.forget()
        #expect(first.pending == nil && store.saved == nil)
        #expect(await mixer.traffic == 0)
    }
}
#endif
