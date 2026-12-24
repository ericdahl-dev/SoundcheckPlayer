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

    private let session: SwitchSession
    /// The switch being asked about. Kept after a cancel, since the dialog's dismissal can cancel before its button.
    @ObservationIgnored private var asking: (folder: URL, stems: [[Int]], read: USBReturnRouting, change: USBReturnRouting, start: @MainActor () -> Void)?
    /// What's loaded, which a cancel goes back to.
    @ObservationIgnored private var loaded: StartStep?
    /// The notice of what's loaded is the hand-set list with no Mixer set up (#9).
    @ObservationIgnored private var loadedByHand = false
    /// The Mixer set up when what's loaded started, and whether a switch was pending then (#166, #167).
    @ObservationIgnored private var loadedHost: String?
    @ObservationIgnored private var loadedSwitched = false
    /// The channels what's loaded started on, which it plays on until it starts again (#225).
    @ObservationIgnored private var loadedStems: [[Int]] = []

    public init(session: SwitchSession) {
        self.session = session
    }

    /// Reads the Mixer for `stems` (each Stem's USB Channels), then plays or asks to switch first. With no Mixer set
    /// up, plays at once with the USB returns to set by hand (#9). On 2 outputs or fewer, plays at once and sends
    /// nothing (#164). `outputs` and `previewMixing` as the Mixer sheet gets
    /// them, so the notice lists what the sheet does (#125); `outputs` nil while the interface isn't known.
    public func play(_ folder: URL, stems: [[Int]], outputs: Int? = nil, previewMixing: Bool = false,
                     start: @escaping @MainActor () -> Void) async {
        // The device's own speaker (#164): the Stems can't reach the Mixer, so it's not read, asked about or switched.
        if session.host != nil, HandSetReturns.isOwnSpeaker(outputs: outputs) {
            begin(folder, stems: stems, notice: SwitchWording.ownSpeaker, start)
            return
        }
        step = .reading(folder)
        switch await session.plan(usbChannels: Set(stems.flatMap { $0 })) {
        case .notSetUp:
            let byHand = session.handSetReturns(stems: stems, outputs: outputs, previewMixing: previewMixing)
            begin(folder, stems: stems, notice: byHand?.note, byHand: true, start)
        case .nothingToSwitch:
            begin(folder, stems: stems, notice: nil, start)
        case .unreachable:
            begin(folder, stems: stems, notice: "Mixer not found. Playing without switching inputs.", start)
        case .switchNeeded(let read, let change):
            asking = (folder, stems, read, change, start)
            step = .asking(folder, change)
        case .otherMixerPending(let other):
            // Play without switching (#64), the simpler of the brief's two choices: the first Mixer is restored first.
            begin(folder, stems: stems, notice: SwitchSession.otherMixerNote(other) + " Playing without switching inputs.", start)
        case .blocksNotOffered:
            // An X32 or M32 where this build doesn't switch (#104): say so. A Mixer is set up, so like the Mixer sheet
            // it lists no returns to set by hand (#162).
            begin(folder, stems: stems, notice: SwitchWording.blocksNotOffered, start)
        }
    }

    /// Play on what's loaded and paused (#166, #167). With no switch pending, goes through `play` again (read, ask,
    /// switch) only when something changed since it started: a Mixer set up since (#167), a Restore since (#166), or
    /// it started on the own speaker (#214). Otherwise `resume` at once, sending nothing, so Play without switching
    /// holds for the rest of that play. `resume` goes on from the position. On what's loaded, the switch is planned from
    /// the channels it started on, not `stems`, which Edit channels may have changed since (#225).
    public func playAgain(_ folder: URL, stems: [[Int]], outputs: Int? = nil,
                          resume: @escaping @MainActor () -> Void) async {
        var ownSpeaker = false
        var stems = stems
        if case .playing(let loadedFolder, let notice)? = loaded {
            ownSpeaker = notice == SwitchWording.ownSpeaker
            if loadedFolder == folder { stems = loadedStems }
        }
        guard session.pending == nil, session.host != loadedHost || loadedSwitched || ownSpeaker else {
            resume()
            return
        }
        await play(folder, stems: stems, outputs: outputs, start: resume)
    }

    /// Switches the inputs asked about, then plays, saying so when the Mixer doesn't confirm the switch.
    public func switchAndPlay() async {
        guard let asking, let host = session.host else { return }
        self.asking = nil
        step = .reading(asking.folder)
        let result = await session.apply(PendingSwitch(host: host, read: asking.read, change: asking.change))
        let notice: String? = switch result {
        case .confirmed: nil
        case .notConfirmed(let off): "\(off.summary) didn't switch to USB. Check them on the mixer."
        case .unreachable: "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer."
        case .trimsNotConfirmed: nil  // Play never changes trims
        case .otherMixerPending(let other): SwitchSession.otherMixerNote(other) + " Playing without switching inputs."
        case .restoreFirst: SwitchWording.restoreFirst + " Playing without switching inputs."
        case .blocksOnly: nil  // only the Mixer sheet's single inputs are refused this way
        }
        begin(asking.folder, stems: asking.stems, notice: notice, asking.start)
    }

    public func playWithoutSwitching() {
        guard let asking else { return }
        self.asking = nil
        begin(asking.folder, stems: asking.stems, notice: nil, asking.start)
    }

    /// Back to what's loaded, starting nothing.
    public func cancel() {
        if case .asking = step { step = loaded }
    }

    /// What `folder`'s player screen says under its chips once it plays (#124): the Mixer wasn't found, didn't confirm
    /// the switch, or wasn't switched and why. Nil with nothing to say, for another Take or folder, and with no Mixer
    /// set up: that list of returns to set by hand is the Mixer sheet's, behind its chip (#65). `outputs` is what
    /// `folder` plays to now: past 2, the own-speaker notice from Play no longer holds, as Output changed (#214).
    public func switchNotice(for folder: URL, outputs: Int? = nil) -> String? {
        guard case .playing(folder, let notice) = step, !loadedByHand else { return nil }
        if notice == SwitchWording.ownSpeaker, let outputs, !HandSetReturns.isOwnSpeaker(outputs: outputs) { return nil }
        return notice
    }

    private func begin(_ folder: URL, stems: [[Int]], notice: String?, byHand: Bool = false, _ start: @MainActor () -> Void) {
        start()
        loadedStems = stems
        loadedByHand = byHand
        loadedHost = session.host
        loadedSwitched = session.pending != nil
        step = .playing(folder, notice: notice)
        loaded = step
    }
}
#endif
