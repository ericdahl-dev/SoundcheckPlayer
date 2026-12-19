#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

private let onPreamps = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) }), auxReturn: false)
private let oneToFour = USBReturnRouting(channels: [1: true, 2: true, 3: true, 4: true])
private let take1 = URL(filePath: "/Shows/Gig/Take 1")
private let take2 = URL(filePath: "/Shows/Gig/Take 2")
private let stems: [[Int]] = [[1, 2], [3], [4]]

/// Play on what's loaded and paused (UX-03 #166, UX-04 #167): it resumes, unless the Mixer was set up or the switch
/// put back since this play began; then it goes through the start flow again, and resumes once through.
@MainActor
@Suite("Play on what's loaded resumes, or offers the switch again (UX-03, UX-04)")
struct PlayAgainTests {
    let player = FakePlayer()

    /// A flow on `mixer` at `host`, with its Input Switch for the test to Restore, Forget or set up.
    func makeFlow(_ mixer: InMemoryMixer, host: String? = "fake",
                  store: InMemoryInputSwitchStore = InMemoryInputSwitchStore()) -> (StartFlow, InputSwitch) {
        let inputSwitch = makeInputSwitch(mixer, host: host, store: store)
        return (StartFlow(inputSwitch: inputSwitch), inputSwitch)
    }

    /// Plays take 1 through "Switch and play", as the operator does on its player screen.
    func switchAndPlay(_ flow: StartFlow) async {
        await flow.play(take1, stems: stems, start: player.start(take1))
        #expect(flow.step == .asking(take1, oneToFour))
        await flow.switchAndPlay()
        #expect(player.started == [take1])
    }

    @Test("After Restore, Play asks to switch again, then resumes where it was without loading it again (#166)")
    func playAfterRestoreAsksAgain() async throws {
        let mixer = InMemoryMixer.xAir()
        let (flow, inputSwitch) = makeFlow(mixer)
        await switchAndPlay(flow)
        #expect(await inputSwitch.restore() == .confirmed)
        #expect(try await mixer.usbReturns() == onPreamps)
        #expect(flow.startsAgain(take1))
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(player.resumed == 0, "nothing plays before the answer")
        await flow.switchAndPlay()
        #expect(player.resumed == 1)
        #expect(player.started == [take1], "resumed, not loaded again")
        #expect(flow.step == .playing(take1, notice: nil))
        let state = try await mixer.usbReturns()
        #expect((1...4).allSatisfy { state.channels[$0] == true })
    }

    @Test("After Forget, with the inputs put back by hand, Play asks to switch again (#165, #166)")
    func playAfterForgetAsksAgain() async {
        let mixer = InMemoryMixer.xAir()
        let (flow, inputSwitch) = makeFlow(mixer)
        await switchAndPlay(flow)
        inputSwitch.forget()
        await mixer.setUSBReturns(onPreamps)  // the operator put them back on the desk
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(player.resumed == 0)
    }

    @Test("A Mixer set up after loading is read and offered the switch on the next Play (#167)")
    func mixerSetUpAfterLoadingIsOffered() async {
        let mixer = InMemoryMixer.xAir()
        let (flow, inputSwitch) = makeFlow(mixer, host: nil)
        await flow.play(take1, stems: stems, start: player.start(take1))
        #expect(player.started == [take1])
        #expect(await !mixer.wasTouched)
        inputSwitch.host = "fake"  // set up in the Mixer sheet
        #expect(flow.startsAgain(take1))
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(player.resumed == 0)
        flow.playWithoutSwitching()
        #expect(player.resumed == 1)
        #expect(player.started == [take1])
    }

    @Test("While a switch is pending, Play resumes at once and never reads the Mixer")
    func noReaskWhilePending() async {
        let mixer = InMemoryMixer.xAir()
        let (flow, _) = makeFlow(mixer)
        await switchAndPlay(flow)
        let queries = await mixer.queries
        let writes = await mixer.writes
        #expect(!flow.startsAgain(take1))
        await flow.resume(take1, stems: stems, resume: player.resume)
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(player.resumed == 2)
        #expect(flow.step == .playing(take1, notice: nil))
        #expect(await mixer.queries == queries)
        #expect(await mixer.writes == writes)
    }

    @Test("While a switch is pending on another Mixer, Play resumes at once and touches neither (#64)")
    func noReaskWhileOtherMixerPending() async {
        let store = InMemoryInputSwitchStore()
        #expect(await switchInputs([1, 2, 3, 4], with: makeInputSwitch(InMemoryMixer.xAir(), host: "10.0.0.1", store: store)) == .confirmed)
        let mixer = InMemoryMixer.xAir()
        let (flow, _) = makeFlow(mixer, host: "10.0.0.2", store: store)
        await flow.play(take1, stems: [[5, 6]], start: player.start(take1))
        await flow.resume(take1, stems: [[5, 6]], resume: player.resume)
        #expect(player.resumed == 1)
        #expect(await !mixer.wasTouched)
    }

    @Test("Play without switching holds for the rest of that play: after a Restore or a new address, Play resumes")
    func playWithoutSwitchingHoldsForThePlay() async {
        let mixer = InMemoryMixer.xAir()
        let store = InMemoryInputSwitchStore()
        // Another Take's switch of 5-6 on this Mixer, still waiting for its Restore.
        let (flow, inputSwitch) = makeFlow(mixer, store: store)
        #expect(await switchInputs([5, 6], with: inputSwitch) == .confirmed)
        await flow.play(take1, stems: stems, start: player.start(take1))
        #expect(flow.step == .asking(take1, oneToFour))
        flow.playWithoutSwitching()
        #expect(await inputSwitch.restore() == .confirmed)
        let queries = await mixer.queries
        #expect(!flow.startsAgain(take1))
        await flow.resume(take1, stems: stems, resume: player.resume)
        inputSwitch.host = "10.0.0.9"
        #expect(!flow.startsAgain(take1))
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(player.resumed == 2)
        #expect(await mixer.queries == queries, "nothing read")
    }

    @Test("Played to the end, Play is a new play: the earlier Play without switching no longer holds")
    func playAfterEndStartsFresh() async {
        let mixer = InMemoryMixer.xAir()
        let (flow, _) = makeFlow(mixer)
        await flow.play(take1, stems: stems, start: player.start(take1))
        flow.playWithoutSwitching()
        // Played to the end: the app plays it again through the start flow, from the start.
        await flow.play(take1, stems: stems, start: player.resume)
        #expect(flow.step == .asking(take1, oneToFour))
        flow.cancel()
        // That new play hasn't settled, so Play still asks.
        #expect(flow.startsAgain(take1))
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(player.resumed == 0)
    }

    @Test("Played to the end, then moved back by a jump or a Marker, Play is still a new play: the decline no longer holds")
    func playedToEndThenJumpedStartsFresh() async {
        let mixer = InMemoryMixer.xAir()
        let (flow, _) = makeFlow(mixer)
        await flow.play(take1, stems: stems, start: player.start(take1))
        flow.playWithoutSwitching()
        #expect(!flow.startsAgain(take1))
        flow.ended(take1)
        // The jump makes it paused, not finished, so the app takes the resume path.
        #expect(flow.startsAgain(take1))
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(player.resumed == 0)
    }

    @Test("The end of another Take leaves this one's play as it was")
    func otherTakeEndedKeepsThisPlay() async {
        let (flow, _) = makeFlow(InMemoryMixer.xAir())
        await flow.play(take1, stems: stems, start: player.start(take1))
        flow.playWithoutSwitching()
        flow.ended(take2)
        #expect(!flow.startsAgain(take1))
    }

    @Test("A switch pending on another Mixer when this play began, restored since, makes Play here ask (#64)")
    func otherMixerRestoredThenPlayAsks() async {
        let store = InMemoryInputSwitchStore()
        #expect(await switchInputs([1, 2, 3, 4], with: makeInputSwitch(InMemoryMixer.xAir(), host: "10.0.0.1", store: store)) == .confirmed)
        let mixer = InMemoryMixer.xAir()
        let (flow, inputSwitch) = makeFlow(mixer, host: "fake", store: store)
        await flow.play(take1, stems: stems, start: player.start(take1))
        #expect(player.started == [take1], "played without switching, the first Mixer still to restore")
        #expect(!flow.startsAgain(take1))
        #expect(await inputSwitch.restore() == .confirmed)
        #expect(inputSwitch.pending == nil)
        #expect(flow.startsAgain(take1))
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(flow.step == .asking(take1, oneToFour))
    }

    @Test("A Play without switching on one Take doesn't hold for another")
    func declineEndsWithThePlay() async {
        let mixer = InMemoryMixer.xAir()
        let (flow, inputSwitch) = makeFlow(mixer)
        await flow.play(take1, stems: stems, start: player.start(take1))
        flow.playWithoutSwitching()
        await flow.play(take2, stems: stems, start: player.start(take2))
        await flow.switchAndPlay()
        #expect(await inputSwitch.restore() == .confirmed)
        await flow.resume(take2, stems: stems, resume: player.resume)
        #expect(flow.step == .asking(take2, oneToFour))
    }

    @Test("Pause and Play within one play resume at once, without reading the Mixer: inputs already on USB")
    func pauseResumeNoReaskOnUSB() async {
        let mixer = InMemoryMixer.xAir(sources: oneToFour)
        let (flow, _) = makeFlow(mixer)
        await flow.play(take1, stems: stems, start: player.start(take1))
        #expect(player.started == [take1])
        let queries = await mixer.queries
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(player.resumed == 1)
        #expect(await mixer.queries == queries)
    }

    @Test("Pause and Play resume at once after a Mixer that wasn't found, even once it answers again")
    func pauseResumeNoReaskUnreachable() async {
        let mixer = InMemoryMixer.xAir()
        await mixer.stopAnswering()
        let (flow, _) = makeFlow(mixer)
        await flow.play(take1, stems: stems, start: player.start(take1))
        await mixer.answerAgain()
        let queries = await mixer.queries
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(player.resumed == 1)
        #expect(await mixer.queries == queries)
        #expect(flow.step == .playing(take1, notice: "Mixer not found. Playing without switching inputs."))
    }

    @Test("Pause and Play resume at once after starting on the device's own speaker, whatever the outputs now (#164)")
    func pauseResumeNoReaskOwnSpeaker() async {
        let mixer = InMemoryMixer.xAir()
        let (flow, _) = makeFlow(mixer)
        await flow.play(take1, stems: stems, outputs: 2, start: player.start(take1))
        await flow.resume(take1, stems: stems, outputs: 18, resume: player.resume)
        #expect(player.resumed == 1)
        #expect(await !mixer.wasTouched)
    }

    @Test("Cancel at the question asked again leaves it paused, and the next Play asks again")
    func cancelOnReplayKeepsPaused() async {
        let mixer = InMemoryMixer.xAir()
        let (flow, inputSwitch) = makeFlow(mixer)
        await switchAndPlay(flow)
        #expect(await inputSwitch.restore() == .confirmed)
        await flow.resume(take1, stems: stems, resume: player.resume)
        flow.cancel()
        #expect(player.resumed == 0)
        #expect(player.started == [take1])
        await flow.resume(take1, stems: stems, resume: player.resume)
        #expect(flow.step == .asking(take1, oneToFour))
    }
}
#endif
