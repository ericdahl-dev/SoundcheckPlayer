import Foundation
import Testing

@testable import Availability

/// Where SoundcheckPlayer's links to and from ShowRecorder are offered (the SR <-> SP cross-link). ShowRecorder is on
/// sale, so its product page loads and "Get ShowRecorder" can be at Debug + TestFlight on iOS; on the Mac it stays hidden.
@Suite("ShowRecorder link availability: Debug and TestFlight, never the App Store build")
struct ShowRecorderLinkAvailabilityTests {
    typealias Rule = ShowRecorderLinkAvailability

    @Test("All three rules are at Debug + TestFlight")
    func levels() {
        #expect(Rule.openLevel == .debugAndTestFlight)
        #expect(Rule.storeLevel == .debugAndTestFlight)
        #expect(Rule.incomingLevel == .debugAndTestFlight)
    }

    @Test("Open ShowRecorder: a Debug or TestFlight build offers it, the App Store build never")
    func open() {
        #expect(Rule.openOn(isDebugBuild: true, isTestFlightBuild: false))
        #expect(Rule.openOn(isDebugBuild: false, isTestFlightBuild: true))
        #expect(!Rule.openOn(isDebugBuild: false, isTestFlightBuild: false))
    }

    @Test("Handling an incoming link: a Debug or TestFlight build does, the App Store build only comes to the front")
    func incoming() {
        #expect(Rule.incomingOn(isDebugBuild: true, isTestFlightBuild: false))
        #expect(Rule.incomingOn(isDebugBuild: false, isTestFlightBuild: true))
        #expect(!Rule.incomingOn(isDebugBuild: false, isTestFlightBuild: false))
    }

    @Test("Get ShowRecorder on iOS: a Debug or TestFlight build offers it, the App Store build never")
    func storeOnIOS() {
        #expect(Rule.storeOn(isDebugBuild: true, isTestFlightBuild: false, isMac: false))
        #expect(Rule.storeOn(isDebugBuild: false, isTestFlightBuild: true, isMac: false))
        #expect(!Rule.storeOn(isDebugBuild: false, isTestFlightBuild: false, isMac: false))
    }

    @Test("Get ShowRecorder is hidden on the Mac in every build, until its Mac app is on sale (decision 6)")
    func storeOnMac() {
        #expect(!Rule.storeOfferedOnMac)
        for debug in [true, false] {
            for testFlight in [true, false] {
                #expect(!Rule.storeOn(isDebugBuild: debug, isTestFlightBuild: testFlight, isMac: true))
            }
        }
    }

    @Test("On the Mac the TestFlight check is false, so Debug + TestFlight is Debug only (decision 5)")
    func macIsDebugOnly() {
        #if !os(iOS)
        #expect(!TestFlightBuild.isThisBuild)
        #expect(!Rule.openOn(isDebugBuild: false, isTestFlightBuild: TestFlightBuild.isThisBuild))
        #expect(Rule.openOn(isDebugBuild: true, isTestFlightBuild: TestFlightBuild.isThisBuild))
        #endif
    }

    @Test("The control: Open when installed and on, Get when not installed and the store is on, otherwise hidden")
    func decide() {
        for installed in [true, false] {
            for openOn in [true, false] {
                for storeOn in [true, false] {
                    let expected: ShowRecorderLinkAvailability.Control =
                        if installed { openOn ? .open : .hidden } else { storeOn ? .get : .hidden }
                    #expect(Rule.decide(installed: installed, openOn: openOn, storeOn: storeOn) == expected,
                            "installed \(installed), open \(openOn), store \(storeOn)")
                }
            }
        }
    }

    @Test("Decide, spelled out")
    func decideRows() {
        #expect(Rule.decide(installed: true, openOn: true, storeOn: true) == .open)
        #expect(Rule.decide(installed: true, openOn: true, storeOn: false) == .open)
        #expect(Rule.decide(installed: true, openOn: false, storeOn: true) == .hidden, "installed, but Open is off: no Get")
        #expect(Rule.decide(installed: false, openOn: true, storeOn: true) == .get)
        #expect(Rule.decide(installed: false, openOn: true, storeOn: false) == .hidden, "the Mac")
        #expect(Rule.decide(installed: false, openOn: false, storeOn: true) == .get)
        #expect(Rule.decide(installed: false, openOn: false, storeOn: false) == .hidden)
    }

    @Test("The running build's answers agree with the rule")
    func thisBuild() {
        #if DEBUG
        #expect(Rule.openOnInThisBuild)
        #expect(Rule.incomingOnInThisBuild)
        #endif
        #if os(macOS)
        #expect(!Rule.storeOnInThisBuild)
        #endif
    }
}
