#if canImport(MixerLink)
import MixerLink

/// What a switch changed on the Mixer, kept until it's put back (#8). Saved before anything is written, so a restore
/// is offered after playback and at the next launch, even after a crash.
public struct PendingSwitch: Codable, Equatable, Sendable {
    public var host: String
    public var read: USBReturnRouting
    public var change: USBReturnRouting
    /// The USB trims as read before the Mixer sheet changed them, and what it changed (#76).
    public var readTrims: USBReturnTrims
    public var trimChange: USBReturnTrims

    public init(host: String, read: USBReturnRouting, change: USBReturnRouting,
                readTrims: USBReturnTrims = USBReturnTrims(), trimChange: USBReturnTrims = USBReturnTrims()) {
        self.host = host
        self.read = read
        self.change = change
        self.readTrims = readTrims
        self.trimChange = trimChange
    }
}

/// How a switch or a restore went, from reading the Mixer again after writing. OSC over UDP never says whether a
/// write arrived, so only a read-back can (UX review, 2026-12-02: a Restore off the Mixer's Wi-Fi used to look done).
public enum SwitchResult: Equatable, Sendable {
    /// The Mixer reads back exactly what was written.
    case confirmed
    /// The Mixer answered, but these inputs don't read back as written.
    case notConfirmed(USBReturnRouting)
    /// The Mixer didn't answer the read-back: nothing is known.
    case unreachable
    /// The Mixer answered, but these USB trims don't read back as written (#76).
    case trimsNotConfirmed(USBReturnTrims)
}

/// Switching the Mixer's inputs to USB and putting them back, each confirmed by reading the Mixer again.
public enum MixerSwitch {
    /// Every input on an X-Air, channels 1-16 and the aux return, on USB or on its preamp: the Mixer sheet's "All to
    /// USB" and "All to AD" (#76).
    public static func allInputs(onUSB: Bool) -> USBReturnRouting {
        USBReturnRouting()  // TODO(#76): stub for the red run
    }

    /// The inputs in `wanted` that `readBack` doesn't show as wanted; empty when all match.
    public static func mismatches(wanted: USBReturnRouting, readBack: USBReturnRouting) -> USBReturnRouting {
        var off = USBReturnRouting()
        for (channel, on) in wanted.channels where readBack.channels[channel] != on { off.channels[channel] = on }
        if let aux = wanted.auxReturn, readBack.auxReturn != aux { off.auxReturn = aux }
        return off
    }

    /// Writes `change`, then reads the Mixer back to confirm it.
    public static func apply(_ change: USBReturnRouting, to mixer: some USBReturnControl,
                             attempts: Int = 3, pause: Duration = .milliseconds(150)) async -> SwitchResult {
        await write(change, to: mixer, attempts: attempts, pause: pause)
    }

    /// Writes back what `pending` changed, as it was read before, then reads the Mixer to confirm it.
    public static func restore(_ pending: PendingSwitch, to mixer: some USBReturnControl,
                               attempts: Int = 3, pause: Duration = .milliseconds(150)) async -> SwitchResult {
        await write(pending.read.restoring(pending.change), to: mixer, attempts: attempts, pause: pause)
    }

    /// Writes `wanted`, then reads it back up to `attempts` times, `pause` apart, until it matches. A Mixer that
    /// stops answering is `unreachable`; one that answers but never matches is `notConfirmed` with what's off.
    private static func write(_ wanted: USBReturnRouting, to mixer: some USBReturnControl, attempts: Int,
                              pause: Duration) async -> SwitchResult {
        await mixer.setUSBReturns(wanted)
        var off = wanted
        for attempt in 0..<max(attempts, 1) {
            if attempt > 0 || pause > .zero { try? await Task.sleep(for: pause) }
            guard let readBack = try? await mixer.usbReturns() else { return .unreachable }
            off = mismatches(wanted: wanted, readBack: readBack)
            if off.isEmpty { return .confirmed }
        }
        return .notConfirmed(off)
    }
}
#endif
