#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

// These tests run the app's flow and wording on ShowKit's Input Switch module (#121), against its public in-memory
// Mixer and store. No socket, no real Mixer.

/// An Input Switch for `mixer`, with nothing waiting between a write and its read-back.
@MainActor
func makeInputSwitch(_ mixer: any InputSwitchMixer, host: String? = "fake",
                     store: any InputSwitchStore = InMemoryInputSwitchStore(), blocks: Bool = false) -> InputSwitch {
    let inputSwitch = InputSwitch(host: host, store: store, pause: .zero) { _ in mixer }
    inputSwitch.switchesBlocks = blocks
    return inputSwitch
}

/// Plans a switch of `usbChannels` and makes it, as "Switch and play" does. Nil when there was nothing to switch.
@MainActor
@discardableResult
func switchInputs(_ usbChannels: Set<Int>, with inputSwitch: InputSwitch) async -> InputSwitchResult? {
    guard case .switchNeeded(let record) = await inputSwitch.plan(usbChannels: usbChannels) else { return nil }
    return await inputSwitch.apply(record)
}

extension InMemoryMixer {
    /// The X32 blocks of every write of inputs sent, in order.
    var blockWrites: [X32InputBlocks?] {
        writes.compactMap { if case .sources(let routing) = $0 { routing.inputBlocks } else { nil } }
    }

    /// Whether anything was asked of the Mixer or sent to it.
    var wasTouched: Bool { queries > 0 || !writes.isEmpty }
}

/// A Mixer whose read waits until it's opened, to see the step while the Mixer is read. The in-memory Mixer answers at
/// once, so this stands at the module's seam for that one test.
actor WaitingMixer: InputSwitchMixer {
    private var waiting: CheckedContinuation<Void, Never>?
    var isWaiting: Bool { waiting != nil }

    func capabilities() async throws(InputSwitchProblem) -> InputSwitchCapabilities { .xAir }
    func usbReturns() async throws(InputSwitchProblem) -> USBReturnRouting {
        await withCheckedContinuation { waiting = $0 }
        return USBReturnRouting(channels: [1: true])
    }
    func setUSBReturns(_ routing: USBReturnRouting) async {}
    func usbTrims() async throws(InputSwitchProblem) -> USBReturnTrims { USBReturnTrims() }
    func setUSBTrims(_ trims: USBReturnTrims) async {}
    func open() { waiting?.resume(); waiting = nil }
}
#endif
