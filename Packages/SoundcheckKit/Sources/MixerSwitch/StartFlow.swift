#if canImport(MixerLink)
import Foundation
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

/// One start-playing flow for a Take and a folder of Stems (#32). The screens draw `step` and call these.
@MainActor
@Observable
public final class StartFlow {
    public private(set) var step: StartStep?

    public init(session: SwitchSession) {}

    public func play(_ folder: URL, usbChannels: Set<Int>, start: @escaping @MainActor () -> Void) async {}
    public func switchAndPlay() async {}
    public func playWithoutSwitching() {}
    public func cancel() {}
}
#endif
