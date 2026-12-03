#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

private let take = URL(filePath: "/Shows/Gig/Take 1")

/// Every reason the Input Switch module gives for a Mixer it couldn't reach.
private let reasons: [InputSwitchProblem] = [
    .noReply, .networkUnreachable, .localNetworkDenied, .invalidAddress, .hostNotFound, .cantConnect(port: 10024, code: 22),
    .notSwitchable, .other("something else"),
]

/// What the app says about the results the Input Switch module added (#121): an unreachable Mixer now comes with a
/// reason, and a Mixer without USB trims says so. Every sentence that was there before reads exactly as it did.
@MainActor
@Suite("The wording of the Input Switch module's new results (#121)")
struct InputSwitchWordingTests {
    let player = FakePlayer()

    @Test("A Mixer that can't be read plays without switching and says what it said before, whatever the reason", arguments: reasons)
    func notFound(_ reason: InputSwitchProblem) async {
        let mixer = InMemoryMixer.xAir()
        await mixer.stopAnswering(reason)
        let flow = StartFlow(inputSwitch: InputSwitch(host: "fake", store: InMemoryInputSwitchStore(), pause: .zero) { _ in mixer })
        await flow.play(take, stems: [[1]], start: player.start(take))
        #expect(player.started == [take])
        #expect(flow.step == .playing(take, notice: "Mixer not found. Playing without switching inputs."))
        #expect(flow.switchNotice(for: take) == "Mixer not found. Playing without switching inputs.")
        #expect(await mixer.writes.isEmpty)
    }

    @Test("A Mixer that stops answering during the switch plays with the notice it had before, whatever the reason", arguments: reasons)
    func stoppedAnswering(_ reason: InputSwitchProblem) async {
        let mixer = InMemoryMixer.xAir()
        let flow = StartFlow(inputSwitch: InputSwitch(host: "fake", store: InMemoryInputSwitchStore(), pause: .zero) { _ in mixer })
        await flow.play(take, stems: [[1, 2]], start: player.start(take))
        await mixer.stopAnswering(reason)
        await flow.switchAndPlay()
        #expect(flow.step == .playing(take, notice:
            "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer."))
    }

    @Test("A Restore or a Mixer sheet change that can't reach the Mixer reads as before, whatever the reason", arguments: reasons)
    func unreachable(_ reason: InputSwitchProblem) {
        #expect(SwitchWording.restoreProblem(.unreachable(reason), host: "192.168.1.1")
                == "Couldn't reach the mixer at 192.168.1.1. Join its network, then press Restore again.")
        #expect(SwitchWording.inputsProblem(.unreachable(reason), host: "192.168.1.1")
                == "Couldn't reach the mixer at 192.168.1.1. Join its network, then try again.")
    }

    @Test("Setting the USB trims on a Mixer that has none says so, and nothing was asked for or written")
    func noTrims() async {
        let mixer = InMemoryMixer.x32()
        let inputSwitch = InputSwitch(host: "fake", store: InMemoryInputSwitchStore(), pause: .zero) { _ in mixer }
        let result = await inputSwitch.setAllUSBTrimsToZero()
        #expect(result == .noTrims)
        #expect(SwitchWording.inputsProblem(result, host: "fake") == "This mixer has no USB trims to set.")
        #expect(await mixer.trimQueries == 0)
        #expect(await mixer.writes.isEmpty)
        #expect(inputSwitch.pending == nil)
        // It is a refusal, never a Restore's outcome.
        #expect(SwitchWording.restoreProblem(.noTrims, host: "fake") == nil)
    }

    @Test("The note about another Mixer's pending Restore is the app's wording now, word for word")
    func otherMixerNote() {
        #expect(SwitchWording.otherMixerNote("10.0.0.1") == "Inputs on the mixer at 10.0.0.1 are still switched. Restore them first.")
        #expect(SwitchWording.inputsProblem(.otherMixerPending("10.0.0.1"), host: "10.0.0.2")
                == "Inputs on the mixer at 10.0.0.1 are still switched. Restore them first.")
    }
}
#endif
