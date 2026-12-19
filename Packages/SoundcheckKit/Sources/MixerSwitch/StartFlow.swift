#if canImport(MixerLink)
import Foundation
import HandSet
import MixerLink
import Observation

/// What the screen shows after Play on a Take or a folder of Stems (#32).
public enum StartStep: Equatable, Sendable {
    /// Reading or switching the Mixer: a spinner on that Play.
    case reading(URL)
    /// Asking before switching these inputs to USB.
    case asking(URL, USBReturnRouting)
    /// Started: the one row that shows the status, with what the operator should know about the switch.
    case playing(URL, notice: String?)
}

/// One start-playing flow for a Take and a folder of Stems (#32). The screens draw `step` and call these. With no
/// Mixer set up, Play starts at once and nothing goes to the network; a switch the Mixer doesn't confirm still plays,
/// with a notice.
@MainActor
@Observable
public final class StartFlow {
    public private(set) var step: StartStep?

    /// ShowKit's Input Switch module (#121): it reads the Mixer, makes the Restore record, switches and confirms.
    private let inputSwitch: InputSwitch
    /// The switch being asked about, as the module planned it. Kept after a cancel, since the dialog's dismissal can
    /// cancel before its button.
    @ObservationIgnored private var asking: (folder: URL, record: InputSwitchRecord, start: @MainActor () -> Void)?
    /// What's loaded, which a cancel goes back to.
    @ObservationIgnored private var loaded: StartStep?
    /// The notice of what's loaded is the hand-set list with no Mixer set up (#9).
    @ObservationIgnored private var loadedByHand = false
    /// What the loaded item's play settled on (UX-03, UX-04), which says whether Play after a pause resumes or asks
    /// again. Nil for a new play until it starts.
    @ObservationIgnored private var settled: (folder: URL, play: SettledPlay)?

    public init(inputSwitch: InputSwitch) {
        self.inputSwitch = inputSwitch
    }

    /// Reads the Mixer for `stems` (each Stem's USB Channels), then plays or asks to switch first. With no Mixer set
    /// up, plays at once with the USB returns to set by hand (#9). On 2 outputs or fewer, plays at once and sends
    /// nothing (#164). `outputs` and `previewMixing` as the Mixer sheet gets
    /// them, so the notice lists what the sheet does (#125); `outputs` nil while the interface isn't known.
    public func play(_ folder: URL, stems: [[Int]], outputs: Int? = nil, previewMixing: Bool = false,
                     start: @escaping @MainActor () -> Void) async {
        // A new play of this item (after the end, or asked again): what the last one settled on no longer holds.
        if settled?.folder == folder { settled = nil }
        // The device's own speaker (#164): the Stems can't reach the Mixer, so it's not read, asked about or switched.
        if inputSwitch.host != nil, HandSetReturns.isOwnSpeaker(outputs: outputs) {
            begin(folder, notice: SwitchWording.ownSpeaker, start)
            return
        }
        step = .reading(folder)
        switch await inputSwitch.plan(usbChannels: Set(stems.flatMap { $0 })) {
        case .notSetUp:
            // No Mixer to switch, so the list of USB returns to set by hand (#9), by the Mixer sheet's rule (#125).
            // Nothing is sent.
            let byHand = HandSetReturns(stems: stems, outputs: outputs, previewMixing: previewMixing)
            begin(folder, notice: byHand.note, byHand: true, start)
        case .nothingToSwitch:
            begin(folder, notice: nil, start)
        case .unreachable:
            // Whatever the reason the module gives, said as before (#121).
            begin(folder, notice: "Mixer not found. Playing without switching inputs.", start)
        case .switchNeeded(let record):
            asking = (folder, record, start)
            step = .asking(folder, record.change)
        case .otherMixerPending(let other):
            // Play without switching (#64), the simpler of the brief's two choices: the first Mixer is restored first.
            begin(folder, notice: SwitchWording.otherMixerNote(other) + " Playing without switching inputs.", start)
        case .blocksNotOffered:
            // An X32 or M32 where this build doesn't switch (#104): say so, with the returns to set by hand.
            let byHand = HandSetReturns(stems: stems, outputs: outputs, previewMixing: previewMixing)
            begin(folder, notice: byHand.note(why: SwitchWording.blocksNotOffered), start)
        }
    }

    /// Whether Play on `folder`, loaded and paused, goes through the start flow again (UX-03, UX-04).
    /// It does when a Mixer was set up since this play began (#167), or the switch it began with was put back by
    /// Restore or Forget (#166). Never while a switch is pending, and never after "Play without switching" (`ReplayRule`).
    public func startsAgain(_ folder: URL) -> Bool {
        ReplayRule.startsAgain(settled: settled?.folder == folder ? settled?.play : nil, host: inputSwitch.host,
                               pending: inputSwitch.pending != nil)
    }

    /// Play on `folder`, loaded and paused (UX-03, UX-04): resumes at once, reading nothing, or goes through the start
    /// flow again (read, ask, switch) when `startsAgain(folder)`, resuming once through. `resume` goes on from where it
    /// was paused; it never loads the item again.
    public func resume(_ folder: URL, stems: [[Int]], outputs: Int? = nil, previewMixing: Bool = false,
                       resume: @escaping @MainActor () -> Void) async {
        guard startsAgain(folder) else { return resume() }
        await play(folder, stems: stems, outputs: outputs, previewMixing: previewMixing, start: resume)
    }

    /// `folder` played to the end (UX-03): its next Play is a new play, even after a jump or a Marker turns the end
    /// back into a pause, so what this play settled on no longer holds.
    public func ended(_ folder: URL) {
        if settled?.folder == folder { settled = nil }
    }

    /// Switches the inputs asked about, then plays, saying so when the Mixer doesn't confirm the switch.
    public func switchAndPlay() async {
        guard let asking, inputSwitch.host != nil else { return }
        self.asking = nil
        step = .reading(asking.folder)
        let result = await inputSwitch.apply(asking.record)
        let notice: String? = switch result {
        case .confirmed: nil
        case .notConfirmed(let off): "\(off.summary) didn't switch to USB. Check them on the mixer."
        case .unreachable: "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer."
        case .trimsNotConfirmed: nil  // Play never changes trims
        case .otherMixerPending(let other): SwitchWording.otherMixerNote(other) + " Playing without switching inputs."
        case .restoreFirst: SwitchWording.restoreFirst + " Playing without switching inputs."
        case .blocksOnly, .noTrims: nil  // only the Mixer sheet's changes are refused these ways
        }
        begin(asking.folder, notice: notice, asking.start)
    }

    public func playWithoutSwitching() {
        guard let asking else { return }
        self.asking = nil
        begin(asking.folder, notice: nil, asking.start)
        // Honored for the rest of this play (UX-03).
        settled?.play.declined = true
    }

    /// Back to what's loaded, starting nothing.
    public func cancel() {
        if case .asking = step { step = loaded }
    }

    /// What `folder`'s player screen says under its chips once it plays (#124): the Mixer wasn't found, didn't confirm
    /// the switch, or wasn't switched and why. Nil with nothing to say, for another Take or folder, and with no Mixer
    /// set up: that list of returns to set by hand is the Mixer sheet's, behind its chip (#65).
    public func switchNotice(for folder: URL) -> String? {
        guard case .playing(folder, let notice) = step, !loadedByHand else { return nil }
        return notice
    }

    private func begin(_ folder: URL, notice: String?, byHand: Bool = false, _ start: @MainActor () -> Void) {
        start()
        loadedByHand = byHand
        step = .playing(folder, notice: notice)
        loaded = step
        settled = (folder, SettledPlay(host: inputSwitch.host, switched: inputSwitch.pending != nil))
    }
}
#endif
