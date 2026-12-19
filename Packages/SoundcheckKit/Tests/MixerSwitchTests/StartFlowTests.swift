#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

/// A player stand-in: what was started, in order.
@MainActor
final class FakePlayer {
    private(set) var started: [URL] = []
    /// How many times Play resumed what's loaded, where it was paused (UX-03, UX-04).
    private(set) var resumed = 0
    func start(_ folder: URL) -> @MainActor () -> Void { { self.started.append(folder) } }
    var resume: @MainActor () -> Void { { self.resumed += 1 } }
}

private let onPreamps = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) }), auxReturn: false)
private let oneToFour = USBReturnRouting(channels: [1: true, 2: true, 3: true, 4: true])
private let take1 = URL(filePath: "/Shows/Gig/Take 1")
private let take2 = URL(filePath: "/Shows/Gig/Take 2")

@MainActor
@Suite("One start-playing flow for a Take and a folder of Stems (#32)")
struct StartFlowTests {
    let player = FakePlayer()

    func makeFlow(_ mixer: any InputSwitchMixer, host: String? = "fake") -> StartFlow {
        StartFlow(inputSwitch: makeInputSwitch(mixer, host: host))
    }

    /// A store holding a switch of channels 1-4 on the Mixer at `host`, still waiting for its Restore.
    func storeWithPendingSwitch(at host: String) async -> InMemoryInputSwitchStore {
        let store = InMemoryInputSwitchStore()
        #expect(await switchInputs([1, 2, 3, 4], with: makeInputSwitch(InMemoryMixer.xAir(), host: host, store: store)) == .confirmed)
        return store
    }

    @Test("With no Mixer set up, Play starts at once with the returns to set by hand, and nothing goes to the network")
    func notSetUp() async {
        let mixer = InMemoryMixer.xAir()
        let flow = makeFlow(mixer, host: nil)
        await flow.play(take1, stems: [[1, 2]], start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: """
            No mixer is set up, so nothing was switched. On the mixer, set these to their USB return:
            • Channels 1-2, a stereo pair
            """))
        #expect(await !mixer.wasTouched)
    }

    @Test("With a restore pending on a different Mixer, Play starts without switching, asks nothing, and says why (#64)")
    func otherMixerPending() async {
        let store = await storeWithPendingSwitch(at: "10.0.0.1")
        let saved = store.stored
        let mixer = InMemoryMixer.xAir()
        let flow = StartFlow(inputSwitch: makeInputSwitch(mixer, host: "10.0.0.2", store: store))
        await flow.play(take1, stems: [[5, 6]], start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: "Inputs on the mixer at 10.0.0.1 are still switched. Restore them first. Playing without switching inputs."))
        #expect(await !mixer.wasTouched)
        #expect(store.stored == saved && saved != nil, "the first Mixer's switch is untouched")
    }

    @Test("While the Mixer is read, the step is reading, for the spinner on that Play")
    func reading() async {
        let mixer = WaitingMixer()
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
        let mixer = InMemoryMixer.xAir()
        await mixer.stopAnswering()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: "Mixer not found. Playing without switching inputs."))
    }

    @Test("Inputs already on USB play at once, with nothing to say")
    func nothingToSwitch() async {
        let flow = makeFlow(InMemoryMixer.xAir(sources: oneToFour))
        await flow.play(take1, stems: [[1, 2]], start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: nil))
    }

    @Test("Inputs on their preamps ask first, naming them, and nothing starts or is written")
    func asks() async throws {
        let mixer = InMemoryMixer.xAir()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(player.started.isEmpty)
        #expect(try await mixer.usbReturns() == onPreamps)
    }

    @Test("On the device's own speaker (2 outputs or fewer), Play asks nothing and sends nothing to the Mixer (#164)",
          arguments: [2, 1])
    func ownSpeaker(outputs: Int) async throws {
        let mixer = InMemoryMixer.xAir()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], outputs: outputs, start: player.start(take1))
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: SwitchWording.ownSpeaker))
        #expect(await mixer.writes.isEmpty, "no rtnsw write")
        #expect(await mixer.queries == 0, "not even a read")
        #expect(try await mixer.usbReturns() == onPreamps)
    }

    @Test("Past 2 outputs, or with the outputs not known yet, Play still asks first, exactly as before (#164)",
          arguments: [3, 18, nil] as [Int?])
    func pastOwnSpeaker(outputs: Int?) async {
        let mixer = InMemoryMixer.xAir()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], outputs: outputs, start: player.start(take1))
        #expect(flow.step == .asking(take1, oneToFour))
        #expect(player.started.isEmpty)
        #expect(await mixer.writes.isEmpty)
        await flow.switchAndPlay()
        #expect(await mixer.writes == [.sources(oneToFour)])
        #expect(player.started == [take1])
    }

    @Test("Switch and play switches, then plays, with nothing to say when the Mixer confirms it")
    func switchConfirmed() async throws {
        let mixer = InMemoryMixer.xAir()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await flow.switchAndPlay()
        let state = try await mixer.usbReturns()
        #expect(state.channels[1] == true && state.channels[4] == true)
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: nil))
    }

    @Test("A switch the Mixer doesn't confirm still plays, but never silently")
    func switchNotConfirmed() async {
        let mixer = InMemoryMixer.xAir()
        await mixer.loseWrites()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await flow.switchAndPlay()
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: "Channels 1-4 didn't switch to USB. Check them on the mixer."))
    }

    @Test("A Mixer that stops answering during the switch plays with a notice")
    func switchLost() async {
        let mixer = InMemoryMixer.xAir()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await mixer.loseWrites()
        await mixer.stopAnswering()
        await flow.switchAndPlay()
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice:
            "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer."))
    }

    @Test("With no Mixer address, the hand-set list follows the Stems, pairs included, and nothing is sent (#9)")
    func handSetWhenNotSetUp() async {
        let mixer = InMemoryMixer.xAir()
        let flow = makeFlow(mixer, host: nil)
        await flow.play(take1, stems: [[1], [2], [17, 18]], start: player.start(take1))
        #expect(flow.step == .playing(take1, notice: """
            No mixer is set up, so nothing was switched. On the mixer, set these to their USB return:
            • Channel 1
            • Channel 2
            • Channels 17-18, a stereo pair
            """))
        #expect(await !mixer.wasTouched)
    }

    @Test("With a Mixer set up, there's no hand-set list, though the Mixer doesn't confirm the switch: Mixer Link switches")
    func noHandSetWhenSetUp() async {
        let mixer = InMemoryMixer.xAir()
        await mixer.loseWrites()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take1, notice: "Channel 1 didn't switch to USB. Check them on the mixer."))
    }

    // MARK: What the routing chip names (#124)

    @Test("After Switch and play the chip's channels are the ones the Mixer confirmed, the aux return as USB 17-18")
    func chipConfirmed() async {
        let inputSwitch = makeInputSwitch(InMemoryMixer.xAir())
        let flow = StartFlow(inputSwitch: inputSwitch)
        await flow.play(take1, stems: [[1], [2], [17, 18]], start: player.start(take1))
        await flow.switchAndPlay()
        #expect(inputSwitch.pending?.confirmedUSBChannels == [1, 2, 17, 18])
        #expect(inputSwitch.pending?.hasUnconfirmedUSB == false)
    }

    @Test("A switch whose writes are lost puts nothing on the chip, and is still there to restore")
    func chipClaimsNothing() async {
        let mixer = InMemoryMixer.xAir()
        await mixer.loseWrites()
        let inputSwitch = makeInputSwitch(mixer)
        let flow = StartFlow(inputSwitch: inputSwitch)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await flow.switchAndPlay()
        #expect(inputSwitch.pending?.confirmedUSBChannels == [])
        #expect(inputSwitch.pending?.hasUnconfirmedUSB == true)
        #expect(inputSwitch.pending?.change == oneToFour)
    }

    @Test("A Mixer that stops answering during the switch puts nothing on the chip")
    func chipUnreachable() async {
        let mixer = InMemoryMixer.xAir()
        let inputSwitch = makeInputSwitch(mixer)
        let flow = StartFlow(inputSwitch: inputSwitch)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await mixer.stopAnswering()
        await flow.switchAndPlay()
        #expect(inputSwitch.pending?.confirmedUSBChannels == [])
        #expect(inputSwitch.pending?.hasUnconfirmedUSB == true)
    }

    // MARK: What reaches the player screen (#124)

    @Test("The player screen is told when the Mixer isn't found: on that Take's screen, not another's (#124)")
    func noticeNotFound() async {
        let mixer = InMemoryMixer.xAir()
        await mixer.stopAnswering()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        #expect(flow.switchNotice(for: take1) == "Mixer not found. Playing without switching inputs.")
        #expect(flow.switchNotice(for: take2) == nil)
    }

    @Test("The player screen is told when the Mixer doesn't confirm the switch, or stops answering during it (#124)")
    func noticeNotConfirmed() async {
        let mixer = InMemoryMixer.xAir()
        await mixer.loseWrites()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        await flow.switchAndPlay()
        #expect(flow.switchNotice(for: take1) == "Channels 1-4 didn't switch to USB. Check them on the mixer.")

        await flow.play(take2, stems: [[1, 2, 3, 4]], start: player.start(take2))
        await mixer.loseWrites()
        await mixer.stopAnswering()
        await flow.switchAndPlay()
        #expect(flow.switchNotice(for: take2)
                == "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer.")
        #expect(flow.switchNotice(for: take1) == nil)
    }

    @Test("The player screen is told when a restore pending on another Mixer held the switch back (#64, #124)")
    func noticeOtherMixer() async {
        let store = await storeWithPendingSwitch(at: "10.0.0.1")
        let flow = StartFlow(inputSwitch: makeInputSwitch(InMemoryMixer.xAir(), host: "10.0.0.2", store: store))
        await flow.play(take1, stems: [[5, 6]], start: player.start(take1))
        #expect(flow.switchNotice(for: take1)
                == "Inputs on the mixer at 10.0.0.1 are still switched. Restore them first. Playing without switching inputs.")
    }

    @Test("A confirmed switch, or inputs already on USB, leave the player screen nothing to say (#124)")
    func noticeNothing() async {
        let flow = makeFlow(InMemoryMixer.xAir())
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        #expect(flow.switchNotice(for: take1) == nil, "still asking")
        await flow.switchAndPlay()
        #expect(flow.switchNotice(for: take1) == nil)
        await flow.play(take2, stems: [[1, 2]], start: player.start(take2))
        #expect(flow.switchNotice(for: take2) == nil)
    }

    @Test("With no Mixer set up, the list to set by hand is the Mixer sheet's and its chip's, not this notice (#65, #124)")
    func noticeNotSetUp() async {
        let flow = makeFlow(InMemoryMixer.xAir(), host: nil)
        await flow.play(take1, stems: [[1, 2]], start: player.start(take1))
        #expect(flow.switchNotice(for: take1) == nil)
    }

    @Test("A notice stays with what's loaded when Play on another Take is canceled (#124)")
    func noticeAfterCancel() async {
        let mixer = InMemoryMixer.xAir()
        await mixer.stopAnswering()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        await mixer.answerAgain()
        await flow.play(take2, stems: [[5, 6]], start: player.start(take2))
        flow.cancel()
        #expect(flow.switchNotice(for: take1) == "Mixer not found. Playing without switching inputs.")
    }

    @Test("Play without switching plays and writes nothing")
    func withoutSwitching() async throws {
        let mixer = InMemoryMixer.xAir()
        let flow = makeFlow(mixer)
        await flow.play(take1, stems: [[1, 2, 3, 4]], start: player.start(take1))
        flow.playWithoutSwitching()
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: nil))
        #expect(try await mixer.usbReturns() == onPreamps)
    }

    @Test("Cancel starts nothing, and the status stays with what's loaded")
    func cancel() async {
        let mixer = InMemoryMixer.xAir(sources: oneToFour)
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
        let flow = makeFlow(InMemoryMixer.xAir())
        await flow.play(take1, stems: [[1]], start: player.start(take1))
        flow.cancel()
        await flow.switchAndPlay()
        #expect(player.started == [take1])
        #expect(flow.step == .playing(take1, notice: nil))
    }
}
#endif
