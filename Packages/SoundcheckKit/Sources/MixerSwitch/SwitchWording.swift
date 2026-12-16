#if canImport(MixerLink)
import MixerLink

/// What the app says about a switch (#32), in one place so an X-Air and an X32 or M32 (#104) are worded side by side
/// and tested. The X32 wording is seen only where `X32SwitchAvailability` offers the switch; not yet confirmed on a
/// real X32 or M32, checked against fakes and the simulator scene only.
public enum SwitchWording {
    /// The question before a switch: "Switch Channels 1-4 to USB?". On an X32 the change lists every input of each
    /// block, so playing on 1-12 asks about Channels 1-16.
    public static func question(_ change: USBReturnRouting) -> String {
        "Switch \(change.summary) to USB?"
    }

    /// What the question means, and how to undo it: the Restore button, which shows once nothing plays (UX-11). On an
    /// X32 or M32 it says that whole blocks of 8 switch.
    public static func detail(_ change: USBReturnRouting) -> String {
        let restore = "until you press Restore. Restore shows whenever playback is paused or stopped."
        guard change.inputBlocks != nil else {
            return "Those channels will play the Stems instead of their inputs \(restore)"
        }
        return "This mixer switches its inputs in blocks of 8. Every channel named here switches, also the ones "
            + "nothing plays on, and takes USB instead of its input \(restore)"
    }

    /// Why an X32 or M32 wasn't switched, said before the list of USB returns to set by hand.
    public static let blocksNotOffered =
        "This mixer is an X32 or M32, and this app doesn't switch its inputs yet, so nothing was switched."

    /// Why nothing was switched when playing to the device's own speaker, 2 outputs or fewer (#164): the Stems can't
    /// reach the mixer, so a switch would only silence its inputs.
    public static let ownSpeaker =
        "This device isn't connected to the mixer over USB, so nothing on the mixer was switched."

    /// A switch refused because an earlier one, still pending, can't take it in (`InputSwitchResult.restoreFirst`).
    public static let restoreFirst = "Inputs are still switched from before. Restore them first."

    /// A switch held back because a Restore is still pending on the Mixer at `host`, another address than the one
    /// set up now (#64).
    public static func otherMixerNote(_ host: String) -> String {
        "Inputs on the mixer at \(host) are still switched. Restore them first."
    }

    /// Every input `routing` lists, whatever it was to be set to: "Channels 1-4 and the aux return", "Channel 7". An
    /// X32's or M32's block is named by its 8 inputs. `summary` alone names only the inputs going on USB, so what a
    /// Restore or an "All to AD" didn't put back read as "Nothing" (#134).
    public static func inputs(_ routing: USBReturnRouting) -> String {
        var named = Set(routing.channels.keys)
        for block in (routing.inputBlocks?.banks ?? [:]).keys { named.formUnion(X32InputBlocks.inputs(ofBlock: block)) }
        return USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: named.map { ($0, true) }),
                                auxReturn: routing.auxReturn.map { _ in true }).summary
    }

    /// "The USB trims on channels 1, 7 and the aux return", for a trim write the Mixer didn't confirm (#76).
    public static func trims(_ trims: USBReturnTrims) -> String {
        let named = inputs(USBReturnRouting(channels: trims.channels.mapValues { _ in true }, auxReturn: trims.auxReturn.map { _ in true }))
        return "The USB trims on \(named.prefix(1).lowercased() + named.dropFirst())"
    }

    /// The question before a pending switch is forgotten (#165): one tap used to drop the only Restore.
    public static let forgetQuestion = "Forget the switch?"

    /// What forgetting `pending` means: everything it changed, by name, stays as the Mixer has it now.
    public static func forgetDetail(_ pending: InputSwitchRecord) -> String {
        func lowercased(_ text: String) -> String { text.prefix(1).lowercased() + text.dropFirst() }
        var changed: [String] = []
        if !pending.change.isEmpty { changed.append(lowercased(inputs(pending.change))) }
        if !pending.trimChange.isEmpty { changed.append(lowercased(trims(pending.trimChange))) }
        return "SoundcheckPlayer won't put back \(changed.joined(separator: ", or ")). Check the mixer first: nothing is sent to it."
    }

    /// Why the last Restore didn't go through, for the Restore banner: the inputs that didn't go back, by name (#134),
    /// or the Mixer at `host` that didn't answer. Nil when it went through. A Restore is never refused (#64).
    /// `unreachable` reads the same whatever reason the module gives (#121).
    public static func restoreProblem(_ result: InputSwitchResult?, host: String) -> String? {
        switch result {
        case .notConfirmed(let off): "\(inputs(off)) didn't go back. Check the mixer, then press Restore again."
        case .unreachable: "Couldn't reach the mixer at \(host). Join its network, then press Restore again."
        case .trimsNotConfirmed(let off): "\(trims(off)) didn't go back. Check the mixer, then press Restore again."
        case .confirmed, .otherMixerPending, .restoreFirst, .blocksOnly, .noTrims, nil: nil
        }
    }

    /// How the Mixer sheet's last change went, when it didn't go through: the inputs that didn't switch, to USB or
    /// back to their preamps (#134), and the rest. Nil when it did.
    public static func inputsProblem(_ result: InputSwitchResult?, host: String) -> String? {
        switch result {
        case .notConfirmed(let off): "\(inputs(off)) didn't switch. Check them on the mixer."
        case .trimsNotConfirmed(let off): "\(trims(off)) didn't change. Check them on the mixer."
        case .unreachable: "Couldn't reach the mixer at \(host). Join its network, then try again."
        case .otherMixerPending(let other): otherMixerNote(other)
        case .restoreFirst: restoreFirst
        case .blocksOnly: blocksOnly
        case .noTrims: noTrims
        case .confirmed, nil: nil
        }
    }

    /// The Mixer sheet on an X32 or M32, in place of its inputs: no switch per input, and no USB trims.
    public static let blocksOnly = "This mixer switches its inputs in blocks of 8, when you press Play. "
        + "They can't be set one by one here, and it has no USB trims to set."

    /// "Set all USB trims to 0 dB" on a Mixer that has none (`InputSwitchResult.noTrims`, #121): nothing was changed.
    public static let noTrims = "This mixer has no USB trims to set."
}
#endif
