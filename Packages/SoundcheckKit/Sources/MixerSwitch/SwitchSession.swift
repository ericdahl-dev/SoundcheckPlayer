#if canImport(MixerLink)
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
}

/// A Mixer switch from plan to restore (#34). STUB: not implemented yet.
@MainActor
@Observable
public final class SwitchSession {
    public var host: String?
    public private(set) var pending: PendingSwitch?
    public private(set) var restoreProblem: SwitchResult?

    public init(host: String?, store: any PendingSwitchStore, pause: Duration = .milliseconds(150),
                mixer: @escaping (String) -> any USBReturnControl) {
        self.host = host
    }

    public func plan(usbChannels: Set<Int>) async -> SwitchPlan { .unreachable }
    public func apply(_ pending: PendingSwitch) async -> SwitchResult { .unreachable }
    public func restore() async -> SwitchResult? { nil }
    public func forget() {}
}
#endif
