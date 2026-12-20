import Foundation
import Testing

@testable import Availability

/// The levels a feature that ships hidden can be offered at, and how a TestFlight build is told from the App Store's.
@Suite("Availability: the levels and the TestFlight check")
struct AvailabilityTests {
    @Test("Each level is on where it says", arguments: AvailabilityLevel.allCases)
    func levels(level: AvailabilityLevel) {
        #expect(level.isOn(isDebugBuild: true, isTestFlightBuild: false))
        #expect(level.isOn(isDebugBuild: false, isTestFlightBuild: true) == (level != .debugOnly))
        #expect(level.isOn(isDebugBuild: false, isTestFlightBuild: false) == (level == .everyone))
    }

    @Test("There are three levels, from narrowest to widest")
    func allLevels() {
        #expect(AvailabilityLevel.allCases == [.debugOnly, .debugAndTestFlight, .everyone])
    }

    @Test("Only a receipt named as TestFlight names it reads as a TestFlight build")
    func receiptNames() {
        #expect(TestFlightBuild.reads(receiptName: "sandboxReceipt"))
        #expect(!TestFlightBuild.reads(receiptName: "receipt"), "the App Store build's receipt")
        #expect(!TestFlightBuild.reads(receiptName: nil), "no receipt, so not known to be TestFlight")
        #expect(!TestFlightBuild.reads(receiptName: "SandboxReceipt"))
        #expect(!TestFlightBuild.reads(receiptName: ""))
    }

    #if !os(iOS)
    @Test("Off iOS the running build is never read as TestFlight, so Debug + TestFlight is Debug only")
    func notIOS() {
        #expect(!TestFlightBuild.isThisBuild)
    }
    #endif
}
