#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

/// A player stand-in: what was started, in order.
@MainActor
final class FakePlayer {
    private(set) var started: [URL] = []
    func start(_ folder: URL) -> @MainActor () -> Void { { self.started.append(folder) } }
}

/// A Mixer whose read waits until it's opened, to see the step while the Mixer is read.
actor GateMixer: USBReturnControl {
    private var waiting: CheckedContinuation<Void, Never>?
    var isWaiting: Bool { waiting != nil }

    func usbReturns() async throws(MixerLinkProblem) -> USBReturnRouting {
        await withCheckedContinuation { waiting = $0 }
        return USBReturnRouting(channels: [1: true])
    }
    func setUSBReturns(_ routing: USBReturnRouting) async {}
    func open() { waiting?.resume(); waiting = nil }
}

private let onPreamps = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) }), auxReturn: false)
private let oneToFour = USBReturnRouting(channels: [1: true, 2: true, 3: true, 4: true])
private let take1 = URL(filePath: "/Shows/Gig/Take 1")
private let take2 = URL(filePath: "/Shows/Gig/Take 2")

@MainActor
@Suite("One start-playing flow for a Take and a folder of Stems (#32)")
struct StartFlowTests {
    let player = FakePlayer()

    func makeFlow(_ mixer: any USBReturnControl, host: String? = "fake") -> StartFlow {
        StartFlow(session: SwitchSession(host: host, store: MemoryStore(), pause: .zero) { _ in mixer })
    }

    @Test("With no Mixer set up, Play starts at once with the returns to set by hand, and nothing goes to the network")
    func notSetUp() async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer, host: nil)
        await flow.play(take1, stems: [[1, 2]], start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: """
            No mixer is set up, so nothing was switched. On the mixer, set these to their USB return:
            • Channels 1-2, a stereo pair
            """))
        #expect(await mixer.traffic == 0)
    }

    @Test("With a restore pending on a different Mixer, Play starts without switching, asks nothing, and says why (#64)")
    func otherMixerPending() async {
        let store = MemoryStore()
        store.saved = PendingSwitch(host: "10.0.0.1", read: onPreamps, change: oneToFour)
        let mixer = FakeMixer(onPreamps)
        let flow = StartFlow(session: SwitchSession(host: "10.0.0.2", store: store, pause: .zero) { _ in mixer })
        await flow.play(take1, stems: [[5, 6]], start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: "Inputs on the mixer at 10.0.0.1 are still switched. Restore them first. Playing without switching inputs."))
        #expect(await mixer.traffic == 0)
        #expect(store.saved?.host == "10.0.0.1")
    }

    @Test("While the Mixer is read, the step is reading, for the spinner on that Play")
    func reading() async {
        let mixer = GateMixer()
        let flow = makeFlow(mixer)
        let pressed = Task { await flow.play(take1, stems: [[1]], start: player.start(take1)) }
        var tries = 0
        while await !mixer.isWaiting, tries < 100_000 { tries += 1; await Task.yield() }
        #expect(flow.step == .reading(take1))
        #expect(player.started.isEmpty)
        await mixer.open()
        await pressed.value
        #expect(flow.step == .playing(take1, notice: nil))
    }

    @Test("A Mixer that doesn't answer plays without switching, and says so")
    func notFound() async {
        let mixer = FakeMixer(onPreamps)
        await mixer.set(answers: false)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: "Mixer not found. Playing without switching inputs."))
    }

    @Test("Inputs already on USB play at once, with nothing to say")
    func nothingToSwitch() async {
        let flow = makeFlow(FakeMixer(oneToFour))
        await flow.play(take1, stems: [[1, 2]], start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: nil))
    }

    @Test("Inputs on their preamps ask first, naming them, and nothing starts or is written")
    func asks() async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(player.started.isEmpty)
        #expect(await mixer.state == onPreamps)
    }

    @Test("On the device's own speaker (2 outputs or fewer), Play asks nothing and sends nothing to the Mixer (#164)",
          arguments: [2, 1])
    func ownSpeaker(outputs: Int) async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], outputs: outputs, start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: SwitchWording.ownSpeaker))
        #expect(await mixer.written.isEmpty, "no rtnsw write")
        #expect(await mixer.traffic == 0, "not even a read")
        #expect(await mixer.state == onPreamps)
    }

    @Test("The own-speaker notice goes once what's loaded plays to more than 2 outputs, and stays otherwise (#214)")
    func ownSpeakerThenInterface() async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], outputs: 2, start: player.start(take1))
        #expect(flow.switchNotice(for: take1) == SwitchWording.ownSpeaker, "the outputs aren't passed")
        #expect(flow.switchNotice(for: take1, outputs: nil) == SwitchWording.ownSpeaker, "not known")
        #expect(flow.switchNotice(for: take1, outputs: 2) == SwitchWording.ownSpeaker, "still the own speaker")
        #expect(flow.switchNotice(for: take1, outputs: 18) == nil, "Output changed to the XR18 while playing")
        #expect(flow.switchNotice(for: take2, outputs: 2) == nil, "another Take")
        #expect(await mixer.traffic == 0)
    }

    @Test("Other notices stay whatever the outputs, since only the own-speaker one depends on them (#214)")
    func otherNoticeIgnoresOutputs() async {
        let mixer = FakeMixer(onPreamps)
        await mixer.set(answers: false)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1]], outputs: 18, start: player.start(take1))
        #expect(flow.switchNotice(for: take1, outputs: 18) == "Mixer not found. Playing without switching inputs.")
    }

    @Test("Past 2 outputs, or with the outputs not known yet, Play still asks first, exactly as before (#164)",
          arguments: [3, 18, nil] as [Int?])
    func pastOwnSpeaker(outputs: Int?) async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], outputs: outputs, start: player.start(take1))
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(player.started.isEmpty)
        #expect(await mixer.written.isEmpty)
        await flow.switchAndPlay()
        #expect(await mixer.written == ["rtnsw"])
        #expect(player.started == [take1])
    }

    @Test("Switch and play switches, then plays, with nothing to say when the Mixer confirms it")
    func switchConfirmed() async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await flow.switchAndPlay()
        let state = await mixer.state
        #expect(state.channels[1] == true && state.channels[4] == true)
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: nil))
    }

    @Test("A switch the Mixer doesn't confirm still plays, but never silently")
    func switchNotConfirmed() async {
        let mixer = FakeMixer(onPreamps)
        await mixer.set(dropsWrites: true)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await flow.switchAndPlay()
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: "Channels 1-4 didn't switch to USB. Check them on the mixer."))
    }

    @Test("A Mixer that stops answering during the switch plays with a notice")
    func switchLost() async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await mixer.set(dropsWrites: true, answers: false)
        await flow.switchAndPlay()
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice:
            "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer."))
    }

    // MARK: What reaches the player screen (#124)

    @Test("The player screen is told when the Mixer isn't found: on that Take's screen, not another's (#124)")
    func noticeNotFound() async {
        let mixer = FakeMixer(onPreamps)
        await mixer.set(answers: false)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        #expect(flow.switchNotice(for: take1) == "Mixer not found. Playing without switching inputs.")
        #expect(flow.switchNotice(for: take2) == nil)
    }

    @Test("The player screen is told when the Mixer doesn't confirm the switch, or stops answering during it (#124)")
    func noticeNotConfirmed() async {
        let mixer = FakeMixer(onPreamps)
        await mixer.set(dropsWrites: true)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await flow.switchAndPlay()
        #expect(flow.switchNotice(for: take1) == "Channels 1-4 didn't switch to USB. Check them on the mixer.")

        await flow.play(take2, stems: [[1, 2, 3, 4]], start: player.start(take2))
        await mixer.set(dropsWrites: true, answers: false)
        await flow.switchAndPlay()
        #expect(flow.switchNotice(for: take2)
                == "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer.")
        #expect(flow.switchNotice(for: take1) == nil)
    }

    @Test("The player screen is told when a restore pending on another Mixer held the switch back (#64, #124)")
    func noticeOtherMixer() async {
        let store = MemoryStore()
        store.saved = PendingSwitch(host: "10.0.0.1", read: onPreamps, change: oneToFour)
        let flow = StartFlow(session: SwitchSession(host: "10.0.0.2", store: store, pause: .zero) { _ in FakeMixer(onPreamps) })
        await flow.play(take1, stems: [[5, 6]], start: player.start(take1))
        #expect(flow.switchNotice(for: take1)
                == "Inputs on the mixer at 10.0.0.1 are still switched. Restore them first. Playing without switching inputs.")
    }

    @Test("A confirmed switch, or inputs already on USB, leave the player screen nothing to say (#124)")
    func noticeNothing() async {
        let flow = makeFlow(FakeMixer(onPreamps))
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        #expect(flow.switchNotice(for: take1) == nil, "still asking")
        await flow.switchAndPlay()
        #expect(flow.switchNotice(for: take1) == nil)
        await flow.play(take2, stems: [[1, 2]], start: player.start(take2))
        #expect(flow.switchNotice(for: take2) == nil)
    }

    @Test("With no Mixer set up, the list to set by hand is the Mixer sheet's and its chip's, not this notice (#65, #124)")
    func noticeNotSetUp() async {
        let flow = makeFlow(FakeMixer(onPreamps), host: nil)
        await flow.play(take1, stems: [[1, 2]], start: player.start(take1))
        #expect(flow.switchNotice(for: take1) == nil)
    }

    @Test("A notice stays with what's loaded when Play on another Take is canceled (#124)")
    func noticeAfterCancel() async {
        let mixer = FakeMixer(onPreamps)
        await mixer.set(answers: false)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        await mixer.set()
        await flow.play(take2, stems: [[5, 6]], start: player.start(take2))
        flow.cancel()
        #expect(flow.switchNotice(for: take1) == "Mixer not found. Playing without switching inputs.")
    }

    @Test("Play without switching plays and writes nothing")
    func withoutSwitching() async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        flow.playWithoutSwitching()
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: nil))
        #expect(await mixer.state == onPreamps)
    }

    @Test("Cancel starts nothing, and the status stays with what's loaded")
    func cancel() async {
        let mixer = FakeMixer(oneToFour)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        await flow.play(take2, stems: [[5, 6]], start: player.start(take2))
        #expect(flow.step == .asking(take2, USBReturnRouting(channels: [5: true, 6: true])))
        flow.cancel()
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: nil))
    }

    @Test("The choice still goes through when the dialog's dismissal cancels first")
    func cancelThenChoose() async {
        let flow = makeFlow(FakeMixer(onPreamps))
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        flow.cancel()
        await flow.switchAndPlay()
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: nil))
    }

    // MARK: Play again on what's loaded (#166, #167)

    @Test("After Restore, Play on the paused Take reads and asks again, and resumes nothing until answered (#166)")
    func playAgainAfterRestore() async {
        let mixer = FakeMixer(onPreamps)
        let session = SwitchSession(host: "fake", store: MemoryStore(), pause: .zero) { _ in mixer }
        let flow = StartFlow(session: session)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await flow.switchAndPlay()
        #expect(session.pending != nil)
        _ = await session.restore()
        #expect(session.pending == nil)
        #expect(await mixer.state == onPreamps)

        #expect(flow.playAgainReads, "the mini player asks only when Play again would read (#222)")
        let resumed = FakePlayer()
        await flow.playAgain(take1, stems: [[1, 2, 3, 4]], resume: resumed.start(take1))
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(resumed.started.count == 0)
        await flow.switchAndPlay()
        #expect(resumed.started.count == 1)
        #expect(session.pending != nil)
        #expect(player.started == [take1], "resumed, not started again from the top")
        #expect(!flow.playAgainReads, "switched again: the next Play resumes without asking (#222)")
    }

    @Test("A Mixer set up after the item loaded is offered the switch on the next Play (#167)")
    func playAgainAfterSetUp() async {
        let mixer = FakeMixer(onPreamps)
        let session = SwitchSession(host: nil, store: MemoryStore(), pause: .zero) { _ in mixer }
        let flow = StartFlow(session: session)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        #expect(await mixer.traffic == 0)
        session.host = "fake"

        #expect(flow.playAgainReads, "the mini player asks only when Play again would read (#222)")
        let resumed = FakePlayer()
        await flow.playAgain(take1, stems: [[1, 2, 3, 4]], resume: resumed.start(take1))
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(resumed.started.count == 0)
    }

    @Test("While a switch is pending, Play again resumes at once and sends nothing (#166)")
    func playAgainWhilePending() async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await flow.switchAndPlay()
        let traffic = await mixer.traffic

        #expect(!flow.playAgainReads, "the mini player asks only when Play again would read (#222)")
        let resumed = FakePlayer()
        await flow.playAgain(take1, stems: [[1, 2, 3, 4]], resume: resumed.start(take1))
        #expect(resumed.started.count == 1)
        #expect(flow.step == .playing(take1, notice: nil))
        #expect(await mixer.traffic == traffic)
    }

    @Test("After Play without switching, Play again resumes at once for the rest of that play, and asks for a new one")
    func playAgainAfterDeclined() async {
        let mixer = FakeMixer(onPreamps)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        flow.playWithoutSwitching()
        let traffic = await mixer.traffic

        #expect(!flow.playAgainReads, "the mini player asks only when Play again would read (#222)")
        let resumed = FakePlayer()
        await flow.playAgain(take1, stems: [[1, 2, 3, 4]], resume: resumed.start(take1))
        await flow.playAgain(take1, stems: [[1, 2, 3, 4]], resume: resumed.start(take1))
        #expect(resumed.started.count == 2)
        #expect(await mixer.traffic == traffic)
        #expect(flow.step == .playing(take1, notice: nil))

        await flow.play(take2, stems: [[1, 2, 3, 4]], start: player.start(take2))
        #expect(flow.step == .asking(take2, oneToFour), "a new play asks again")
    }

    @Test("Cancel at the question asked again resumes nothing and stays with what's loaded (#166)")
    func playAgainCancel() async {
        let mixer = FakeMixer(onPreamps)
        let session = SwitchSession(host: nil, store: MemoryStore(), pause: .zero) { _ in mixer }
        let flow = StartFlow(session: session)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        let loaded = flow.step
        session.host = "fake"

        #expect(flow.playAgainReads, "the mini player asks only when Play again would read (#222)")
        let resumed = FakePlayer()
        await flow.playAgain(take1, stems: [[1, 2, 3, 4]], resume: resumed.start(take1))
        flow.cancel()
        #expect(resumed.started.count == 0)
        #expect(flow.step == loaded)
        #expect(await mixer.written.isEmpty)
    }

    @Test("Play without switching on one Take doesn't carry over: a Restore after switching the next one asks again (#166)")
    func playAgainDeclinedThenNewPlay() async {
        let mixer = FakeMixer(onPreamps)
        let session = SwitchSession(host: "fake", store: MemoryStore(), pause: .zero) { _ in mixer }
        let flow = StartFlow(session: session)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        flow.playWithoutSwitching()
        await flow.play(take2, stems: [[1, 2, 3, 4]], start: player.start(take2))
        await flow.switchAndPlay()
        _ = await session.restore()

        #expect(flow.playAgainReads, "the mini player asks only when Play again would read (#222)")
        let resumed = FakePlayer()
        await flow.playAgain(take2, stems: [[1, 2, 3, 4]], resume: resumed.start(take2))
        #expect(flow.step == .asking(take2, oneToFour))
        #expect(resumed.started.isEmpty)
    }

    @Test("With nothing changed since Play, Play again resumes at once and doesn't read the Mixer",
          arguments: [true, false])
    func playAgainNothingChanged(answers: Bool) async {
        // Not answering: "Mixer not found". Answering, with the inputs already on USB: nothing to switch.
        let mixer = FakeMixer(oneToFour)
        await mixer.set(answers: answers)
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2]], start: player.start(take1))
        let step = flow.step
        let traffic = await mixer.traffic

        #expect(!flow.playAgainReads, "the mini player asks only when Play again would read (#222)")
        let resumed = FakePlayer()
        await flow.playAgain(take1, stems: [[1, 2]], resume: resumed.start(take1))
        #expect(resumed.started == [take1])
        #expect(flow.step == step)
        #expect(await mixer.traffic == traffic)
    }

    @Test("Played on the own speaker, Play again on the interface is offered the switch (#214)")
    func playAgainAfterOwnSpeaker() async {
        let flow = makeFlow(FakeMixer(onPreamps))
        await flow.play(take1, stems: [[1, 2, 3, 4]], outputs: 2, start: player.start(take1))

        #expect(flow.playAgainReads, "the mini player asks only when Play again would read (#222)")
        let resumed = FakePlayer()
        await flow.playAgain(take1, stems: [[1, 2, 3, 4]], outputs: 18, resume: resumed.start(take1))
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(resumed.started.isEmpty)
    }
}
#endif
