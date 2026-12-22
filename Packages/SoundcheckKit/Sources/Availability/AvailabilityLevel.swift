import Foundation

/// How widely a feature that ships hidden is offered, as in ShowRecorder. Each feature's availability rule names one
/// of these as its `level`; moving the feature up a level, after Eric has tried it on a device, is that one line.
public enum AvailabilityLevel: CaseIterable, Sendable {
    /// Debug builds only.
    case debugOnly
    /// Debug builds, and TestFlight builds, never the App Store build.
    case debugAndTestFlight
    /// Every build.
    case everyone

    public func isOn(isDebugBuild: Bool, isTestFlightBuild: Bool) -> Bool {
        switch self {
        case .debugOnly: isDebugBuild
        case .debugAndTestFlight: isDebugBuild || isTestFlightBuild
        case .everyone: true
        }
    }
}
