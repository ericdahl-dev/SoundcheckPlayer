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

    /// What the question means. On an X32 or M32 it says that whole blocks of 8 switch.
    public static func detail(_ change: USBReturnRouting) -> String {
        guard change.inputBlocks != nil else {
            return "Those channels will play the Stems instead of their inputs until you restore them."
        }
        return "This mixer switches its inputs in blocks of 8. Every channel named here switches, also the ones "
            + "nothing plays on, and takes USB instead of its input until you restore them."
    }

    /// Why an X32 or M32 wasn't switched, said before the list of USB returns to set by hand.
    public static func notOffered(_ answer: X32SwitchAvailability.Answer) -> String {
        switch answer {
        case .on, .notInThisBuild:
            "This mixer is an X32 or M32, and this app doesn't switch its inputs yet, so nothing was switched."
        case .notChecked:
            "This mixer is an X32 or M32. Switching its inputs is only in test builds, and the app couldn't check "
                + "that this is one: open it once with an internet connection. Nothing was switched."
        }
    }

    /// The Mixer sheet's line for an X32 or M32, in place of its inputs.
    public static func sheetNote(_ answer: X32SwitchAvailability.Answer) -> String {
        switch answer {
        case .on: blocksOnly
        case .notInThisBuild: "This mixer is an X32 or M32, and this app doesn't switch its inputs yet."
        case .notChecked:
            "This mixer is an X32 or M32. Switching its inputs is only in test builds, and the app couldn't check "
                + "that this is one: open it once with an internet connection."
        }
    }

    /// A switch refused because an earlier one, still pending, can't take it in (`SwitchResult.restoreFirst`).
    public static let restoreFirst = "Inputs are still switched from before. Restore them first."

    /// The Mixer sheet on an X32 or M32: no switch per input, and no USB trims.
    public static let blocksOnly = "This mixer switches its inputs in blocks of 8, when you press Play. "
        + "They can't be set one by one here, and it has no USB trims to set."
}
#endif
