import Foundation
import Availability
import Testing

@testable import MixerSwitch

/// Where switching an X32's or M32's inputs is offered (#104).
@Suite("X32 switch availability: Debug and TestFlight, never the App Store build")
struct X32SwitchAvailabilityTests {
    @Test("The rule is at Debug + TestFlight")
    func level() {
        #expect(X32SwitchAvailability.level == .debugAndTestFlight)
    }

    @Test("A Debug build offers it")
    func debug() {
        #expect(X32SwitchAvailability.isAvailable(isDebugBuild: true, isTestFlightBuild: false))
        #expect(X32SwitchAvailability.isAvailable(isDebugBuild: true, isTestFlightBuild: true))
    }

    @Test("A TestFlight build offers it")
    func testFlight() {
        #expect(X32SwitchAvailability.isAvailable(isDebugBuild: false, isTestFlightBuild: true))
    }

    @Test("The App Store build never offers it")
    func appStore() {
        #expect(!X32SwitchAvailability.isAvailable(isDebugBuild: false, isTestFlightBuild: false))
    }
}
