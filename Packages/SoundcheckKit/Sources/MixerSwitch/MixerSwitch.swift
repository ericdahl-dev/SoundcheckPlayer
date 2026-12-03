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
    /// The inputs of `change` the Mixer hasn't read back as written (#124), by channel and the aux return; an X32's
    /// block is here as its 8 inputs. All of a switch when it's saved, before the write, so after a crash nothing is
    /// said to be on USB that the Mixer didn't confirm. Restore doesn't read this: it puts back all of `change`.
    public var unconfirmed: USBReturnRouting

    public init(host: String, read: USBReturnRouting, change: USBReturnRouting,
                readTrims: USBReturnTrims = USBReturnTrims(), trimChange: USBReturnTrims = USBReturnTrims(),
                unconfirmed: USBReturnRouting = USBReturnRouting()) {
        self.host = host
        self.read = read
        self.change = change
        self.readTrims = readTrims
        self.trimChange = trimChange
        self.unconfirmed = unconfirmed
    }

    /// The USB Channels the Mixer read back on USB, in order, for the routing chip (#124): `change`'s inputs put on
    /// USB, less the unconfirmed ones. An X-Air's aux return is USB Channels 17-18.
    public var confirmedUSBChannels: [Int] {
        let channels = change.channels.filter { $0.value && unconfirmed.channels[$0.key] == nil }.keys.sorted()
        return channels + (change.auxReturn == true && unconfirmed.auxReturn == nil ? [17, 18] : [])
    }

    /// Whether an input was to go on USB and the Mixer hasn't read it back there (#124).
    public var hasUnconfirmedUSB: Bool {
        unconfirmed.channels.values.contains(true) || unconfirmed.auxReturn == true
    }

    /// Notes how the Mixer read back `written`: its inputs in `off` are unconfirmed, its others confirmed (#124).
    mutating func note(_ written: USBReturnRouting, off: USBReturnRouting) {
        for number in written.channels.keys { unconfirmed.channels[number] = off.channels[number] }
        if written.auxReturn != nil { unconfirmed.auxReturn = off.auxReturn }
    }

    /// A switch saved before #76 has no trims: it loads with none to restore.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        host = try container.decode(String.self, forKey: .host)
        read = try container.decode(USBReturnRouting.self, forKey: .read)
        change = try container.decode(USBReturnRouting.self, forKey: .change)
        readTrims = try container.decodeIfPresent(USBReturnTrims.self, forKey: .readTrims) ?? USBReturnTrims()
        trimChange = try container.decodeIfPresent(USBReturnTrims.self, forKey: .trimChange) ?? USBReturnTrims()
        // A switch saved before #124 loads as it was shown then: all of it on USB.
        unconfirmed = try container.decodeIfPresent(USBReturnRouting.self, forKey: .unconfirmed) ?? USBReturnRouting()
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
    /// Refused: a restore is still pending on the Mixer at this other address (#64), so nothing was saved or sent.
    case otherMixerPending(String)
    /// Refused: a restore is still pending that this switch can't be added to (#104), so nothing was saved or sent. On
    /// an X32 or M32, the earlier switch wrote the desk's other table of input blocks (its Record/Play switch was
    /// moved since), or one of the two has no blocks at all. Restore first.
    case restoreFirst
    /// Refused: this Mixer switches its inputs in blocks of 8 (an X32 or M32, #104), so the Mixer sheet can't set one
    /// input. Nothing was saved or sent.
    case blocksOnly
}

/// Switching the Mixer's inputs to USB and putting them back, each confirmed by reading the Mixer again.
public enum MixerSwitch {
    /// Every input on an X-Air, channels 1-16 and the aux return, on USB or on its preamp: the Mixer sheet's "All to
    /// USB" and "All to AD" (#76).
    public static func allInputs(onUSB: Bool) -> USBReturnRouting {
        USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, onUSB) }), auxReturn: onUSB)
    }

    /// The trims in `wanted` that `readBack` doesn't show as wanted; empty when all match.
    public static func trimMismatches(wanted: USBReturnTrims, readBack: USBReturnTrims) -> USBReturnTrims {
        func off(_ want: Double, _ got: Double?) -> Bool { got.map { abs($0 - want) > 0.01 } ?? true }
        var mismatched = USBReturnTrims()
        for (channel, db) in wanted.channels where off(db, readBack.channels[channel]) { mismatched.channels[channel] = db }
        if let aux = wanted.auxReturn, off(aux, readBack.auxReturn) { mismatched.auxReturn = aux }
        return mismatched
    }

    /// Writes the trims `wanted` lists, then reads them back like `apply`: `trimsNotConfirmed` with what's off.
    public static func apply(trims wanted: USBReturnTrims, to mixer: some USBTrimControl,
                             attempts: Int = 3, pause: Duration = .milliseconds(150)) async -> SwitchResult {
        await mixer.setUSBTrims(wanted)
        var off = wanted
        for attempt in 0..<max(attempts, 1) {
            if attempt > 0 || pause > .zero { try? await Task.sleep(for: pause) }
            guard let readBack = try? await mixer.usbTrims() else { return .unreachable }
            off = trimMismatches(wanted: wanted, readBack: readBack)
            if off.isEmpty { return .confirmed }
        }
        return .trimsNotConfirmed(off)
    }

    /// The trims that undo `pending.trimChange`: each one it touched, back to what was read (0 dB if unread).
    static func restoringTrims(_ pending: PendingSwitch) -> USBReturnTrims {
        var restore = USBReturnTrims()
        for channel in pending.trimChange.channels.keys { restore.channels[channel] = pending.readTrims.channels[channel] ?? 0 }
        if pending.trimChange.auxReturn != nil { restore.auxReturn = pending.readTrims.auxReturn ?? 0 }
        return restore
    }

    /// The inputs in `wanted` that `readBack` doesn't show as wanted; empty when all match. An X32's or M32's block
    /// (#104) matches only when it reads back as the same bank in the same table, so a block put back to the wrong
    /// bank isn't confirmed (ShowKit's `unconfirmed(in:)`).
    public static func mismatches(wanted: USBReturnRouting, readBack: USBReturnRouting) -> USBReturnRouting {
        wanted.unconfirmed(in: readBack)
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
