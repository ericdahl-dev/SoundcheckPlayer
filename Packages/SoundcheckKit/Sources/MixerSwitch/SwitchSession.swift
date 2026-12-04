#if canImport(MixerLink)
import HandSet
import MixerLink
import Observation

/// Where the pending switch is kept between launches: UserDefaults in the app, memory in tests.
@MainActor
public protocol PendingSwitchStore {
    func load() -> PendingSwitch?
    func save(_ pending: PendingSwitch)
    func clear()
}

/// What reading the Mixer before playback found.
public enum SwitchPlan: Equatable, Sendable {
    /// No Mixer address yet: nothing was sent.
    case notSetUp
    /// The Mixer couldn't be read.
    case unreachable
    /// Every input the Take needs is on USB already.
    case nothingToSwitch
    case switchNeeded(read: USBReturnRouting, change: USBReturnRouting)
    /// A restore is still pending on the Mixer at this other address (#64): nothing was read or sent.
    case otherMixerPending(String)
    /// The Mixer is an X32 or M32, whose inputs switch in blocks of 8, and this build doesn't offer that (#104):
    /// nothing was sent after the read.
    case blocksNotOffered
}

/// A Mixer switch from plan to restore (#34). The pending switch is saved before anything is written, and cleared only
/// when the Mixer reads back as it was, or when the operator says they put the inputs back themselves.
@MainActor
@Observable
public final class SwitchSession {
    /// The Mixer's address; nil until it's set up, and nothing is sent until then.
    public var host: String?
    /// What the last switch changed, until it's restored. Loaded from the store, so it survives a crash.
    public private(set) var pending: PendingSwitch?
    /// Why the last restore didn't go through: `unreachable` or `notConfirmed`. Nil once one does.
    public private(set) var restoreProblem: SwitchResult?

    /// Whether this build may switch an X32's or M32's inputs (#104): `X32SwitchAvailability`, set by the app. Off
    /// until then. It never holds back a Restore.
    @ObservationIgnored public var switchesBlocks = false

    private let store: any PendingSwitchStore
    private let pause: Duration
    private let mixer: (String) -> any USBReturnControl

    public init(host: String?, store: any PendingSwitchStore, pause: Duration = .milliseconds(150),
                mixer: @escaping (String) -> any USBReturnControl) {
        self.host = host
        self.store = store
        self.pause = pause
        self.mixer = mixer
        pending = store.load()
    }

    /// The address of a different Mixer than `host` with a restore still pending (#64). A switch here would be merged
    /// under that host and never restored, so none is made until that Mixer is restored or forgotten.
    public var otherMixerPending: String? {
        guard let pending, pending.host != host else { return nil }
        return pending.host
    }

    /// What to tell the operator when `otherMixerPending` holds a switch back (#64).
    public static func otherMixerNote(_ host: String) -> String {
        "Inputs on the mixer at \(host) are still switched. Restore them first."
    }

    /// Reads the Mixer and works out what switching `usbChannels` to USB would change. With a restore pending on a
    /// different Mixer, reads and sends nothing (#64).
    public func plan(usbChannels: Set<Int>) async -> SwitchPlan {
        guard let host else { return .notSetUp }
        if let other = otherMixerPending { return .otherMixerPending(other) }
        guard let read = try? await mixer(host).usbReturns() else { return .unreachable }
        let change = read.switchingOn(usbChannels: usbChannels)
        guard !change.isEmpty else { return .nothingToSwitch }
        guard change.inputBlocks == nil || switchesBlocks else { return .blocksNotOffered }
        return .switchNeeded(read: read, change: change)
    }

    /// Without a Mixer set up, the USB returns to set by hand for `stems` (each Stem's USB Channels), pairs as pairs
    /// (#9), by the Mixer sheet's rule (#125). Nil when a Mixer is set up, as `plan` switches them. Sends nothing.
    public func handSetReturns(stems: [[Int]], outputs: Int? = nil, previewMixing: Bool = false) -> HandSetReturns? {
        host == nil ? HandSetReturns(stems: stems, outputs: outputs, previewMixing: previewMixing) : nil
    }

    /// Saves `pending`, then switches. Only after the operator agreed. A switch while a restore is pending merges into
    /// it (#60): inputs it already changed keep their first read, so one Restore puts back the routing from before both.
    /// A switch for a different Mixer than the one with a restore pending is refused, saving and sending nothing (#64).
    public func apply(_ pending: PendingSwitch) async -> SwitchResult {
        if let earlier = self.pending, earlier.host != pending.host { return .otherMixerPending(earlier.host) }
        // Two switches of inputs merge only when both are input by input (an X-Air), or both wrote the same table of
        // X32 blocks (#104). Otherwise the earlier one stays as it is, so its Restore still puts back what it read.
        if let earlier = self.pending, !earlier.change.isEmpty, !pending.change.isEmpty,
           earlier.change.inputBlocks?.table != pending.change.inputBlocks?.table {
            return .restoreFirst
        }
        var merged = pending
        if let earlier = self.pending {
            merged.unconfirmed = earlier.unconfirmed
            // X32 blocks the same way as inputs (#104): a block changed before keeps its first read.
            if let was = earlier.change.inputBlocks {
                var change = merged.change.inputBlocks ?? X32InputBlocks(table: was.table, banks: [:])
                var read = merged.read.inputBlocks ?? X32InputBlocks(table: was.table, banks: [:])
                for (block, bank) in was.banks {
                    change.banks[block] = bank
                    read.banks[block] = earlier.read.inputBlocks?.banks[block]
                }
                merged.change.inputBlocks = change
                merged.read.inputBlocks = read
            }
            for (number, on) in earlier.change.channels {
                merged.change.channels[number] = on
                merged.read.channels[number] = earlier.read.channels[number]
            }
            if let aux = earlier.change.auxReturn {
                merged.change.auxReturn = aux
                merged.read.auxReturn = earlier.read.auxReturn
            }
            // Trims the same way (#76): one changed before keeps its first read.
            for (number, db) in earlier.trimChange.channels {
                merged.trimChange.channels[number] = db
                merged.readTrims.channels[number] = earlier.readTrims.channels[number]
            }
            if let aux = earlier.trimChange.auxReturn {
                merged.trimChange.auxReturn = aux
                merged.readTrims.auxReturn = earlier.readTrims.auxReturn
            }
        }
        // Saved before the write, with none of this switch confirmed yet (#124).
        merged.note(pending.change, off: pending.change)
        store.save(merged)
        self.pending = merged
        restoreProblem = nil
        var result = SwitchResult.confirmed
        if !pending.change.isEmpty {
            result = await MixerSwitch.apply(pending.change, to: mixer(pending.host), pause: pause)
            // What the Mixer read back, saved again for the routing chip (#124). No answer confirms nothing, and
            // neither does a switch restored or forgotten while the Mixer was written.
            let off: USBReturnRouting? = switch result {
            case .confirmed: USBReturnRouting()
            case .notConfirmed(let missing): missing
            default: nil
            }
            if let off, var read = self.pending {
                read.note(pending.change, off: off)
                store.save(read)
                self.pending = read
            }
        }
        if result == .confirmed, !pending.trimChange.isEmpty {
            guard let trimmer = mixer(pending.host) as? any USBTrimControl else { return .unreachable }
            result = await MixerSwitch.apply(trims: pending.trimChange, to: trimmer, pause: pause)
        }
        return result
    }

    /// From the Mixer sheet (#76): puts the inputs `wanted` lists on USB (true) or their preamps (false). Reads first,
    /// saves what changes, then writes and confirms. Nil when no Mixer is set up.
    public func setSources(_ wanted: USBReturnRouting) async -> SwitchResult? {
        guard let host else { return nil }
        if let other = otherMixerPending { return .otherMixerPending(other) }
        guard let read = try? await mixer(host).usbReturns() else { return .unreachable }
        // An X32 or M32 has no switch per input (#104).
        guard read.inputBlocks == nil else { return .blocksOnly }
        var change = USBReturnRouting()
        for (channel, on) in wanted.channels where read.channels[channel] != on { change.channels[channel] = on }
        if let aux = wanted.auxReturn, read.auxReturn != aux { change.auxReturn = aux }
        guard !change.isEmpty else { return .confirmed }
        return await apply(PendingSwitch(host: host, read: read, change: change))
    }

    /// From the Mixer sheet (#76): sets every USB trim that isn't 0 dB to 0 dB. Never touches AD gain.
    public func setAllUSBTrimsToZero() async -> SwitchResult? {
        guard let host else { return nil }
        if let other = otherMixerPending { return .otherMixerPending(other) }
        guard let trimmer = mixer(host) as? any USBTrimControl, let read = try? await trimmer.usbTrims() else { return .unreachable }
        var change = USBReturnTrims()
        for (channel, db) in read.channels where db != 0 { change.channels[channel] = 0 }
        if let aux = read.auxReturn, aux != 0 { change.auxReturn = 0 }
        guard !change.isEmpty else { return .confirmed }
        return await apply(PendingSwitch(host: host, read: USBReturnRouting(), change: USBReturnRouting(),
                                         readTrims: read, trimChange: change))
    }

    /// Puts back what the pending switch changed, exactly as it was read. Nil when nothing is pending.
    public func restore() async -> SwitchResult? {
        guard let pending else { return nil }
        var result = SwitchResult.confirmed
        if !pending.change.isEmpty {
            result = await MixerSwitch.restore(pending, to: mixer(pending.host), pause: pause)
        }
        // The trims the Mixer sheet changed (#76), after the sources.
        if result == .confirmed, !pending.trimChange.isEmpty {
            if let trimmer = mixer(pending.host) as? any USBTrimControl {
                result = await MixerSwitch.apply(trims: MixerSwitch.restoringTrims(pending), to: trimmer, pause: pause)
            } else {
                result = .unreachable
            }
        }
        if result == .confirmed {
            forget()
        } else {
            restoreProblem = result
        }
        return result
    }

    /// Forgets the pending switch without sending anything (the operator put the inputs back themselves).
    public func forget() {
        store.clear()
        pending = nil
        restoreProblem = nil
    }
}
#endif
