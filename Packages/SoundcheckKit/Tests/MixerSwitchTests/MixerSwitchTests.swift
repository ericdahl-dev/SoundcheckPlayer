#if canImport(MixerLink)
import MixerLink
import Testing

@testable import MixerSwitch

/// An X-Air stand-in: holds which inputs take USB, can drop writes (the phone off the Mixer's Wi-Fi: UDP goes
/// nowhere and says nothing) or stop answering reads.
actor FakeMixer: USBReturnControl {
    var state: USBReturnRouting
    var dropsWrites = false
    var answers = true
    /// Writes that arrive only after this many reads, like a Mixer slow to apply them.
    var lagReads = 0
    private var lagged: USBReturnRouting?

    init(_ state: USBReturnRouting) { self.state = state }

    func set(dropsWrites: Bool = false, answers: Bool = true, lagReads: Int = 0) {
        self.dropsWrites = dropsWrites
        self.answers = answers
        self.lagReads = lagReads
    }

    func usbReturns() async throws(MixerLinkProblem) -> USBReturnRouting {
        guard answers else { throw .noReply(host: "fake") }
        if lagReads > 0 { lagReads -= 1 } else if let lagged { write(lagged); self.lagged = nil }
        return state
    }

    func setUSBReturns(_ routing: USBReturnRouting) async {
        guard !dropsWrites else { return }
        if lagReads > 0 { lagged = routing } else { write(routing) }
    }

    private func write(_ routing: USBReturnRouting) {
        for (channel, on) in routing.channels { state.channels[channel] = on }
        if let aux = routing.auxReturn { state.auxReturn = aux }
    }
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
#endif
