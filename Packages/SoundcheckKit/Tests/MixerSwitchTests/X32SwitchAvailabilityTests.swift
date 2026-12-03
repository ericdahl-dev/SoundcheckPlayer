import Foundation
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

    @Test("Each level is on where it says", arguments: AvailabilityLevel.allCases)
    func levels(level: AvailabilityLevel) {
        #expect(level.isOn(isDebugBuild: true, isTestFlightBuild: false))
        #expect(level.isOn(isDebugBuild: false, isTestFlightBuild: true) == (level != .debugOnly))
        #expect(level.isOn(isDebugBuild: false, isTestFlightBuild: false) == (level == .everyone))
    }

    @Test("Only a receipt named as TestFlight names it reads as a TestFlight build")
    func receiptNames() {
        #expect(TestFlightBuild.reads(receiptName: "sandboxReceipt"))
        #expect(!TestFlightBuild.reads(receiptName: "receipt"), "the App Store build's receipt")
        #expect(!TestFlightBuild.reads(receiptName: nil), "no receipt, so not known to be TestFlight")
        #expect(!TestFlightBuild.reads(receiptName: "SandboxReceipt"))
        #expect(!TestFlightBuild.reads(receiptName: ""))
    }
}
