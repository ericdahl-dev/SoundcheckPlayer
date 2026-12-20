import Availability
import Foundation

/// Where switching an X32's or M32's inputs to USB (#104) is offered: Debug and TestFlight builds, never the App Store
/// build. It is not yet confirmed on a real X32 or M32; checked against fakes and the simulator scene only. Elsewhere
/// the app asks only an X-Air, as before, and never switches an X32.
public enum X32SwitchAvailability {
    /// Where it is offered; moving it up a level is this one line.
    public static let level: AvailabilityLevel = .debugAndTestFlight

    public static func isAvailable(isDebugBuild: Bool, isTestFlightBuild: Bool) -> Bool {
        level.isOn(isDebugBuild: isDebugBuild, isTestFlightBuild: isTestFlightBuild)
    }

    /// The answer for the running app. It is the same for the whole life of an installed build, with or without the
    /// internet.
    public static var isAvailableInThisBuild: Bool {
        #if DEBUG
        let isDebugBuild = true
        #else
        let isDebugBuild = false
        #endif
        return isAvailable(isDebugBuild: isDebugBuild, isTestFlightBuild: TestFlightBuild.isThisBuild)
    }
}
