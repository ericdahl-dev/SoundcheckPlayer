import Foundation

/// Where SoundcheckPlayer's links to and from ShowRecorder are offered (the SR <-> SP cross-link): Debug and
/// TestFlight builds, never the App Store build. Moving a rule up a level, after Eric has tried it on a device, is that
/// one line.
///
/// Three rules:
/// - open ShowRecorder, the "Open ShowRecorder" control;
/// - get ShowRecorder from the store, the "Get ShowRecorder" control, when it isn't installed;
/// - handle an incoming Show link. The URL scheme itself can't be gated, because Info.plist is fixed for each build, so
///   in the App Store build a link only brings the app to the front.
///
/// **On the Mac, Debug + TestFlight means Debug only.** `TestFlightBuild.isThisBuild` is always false there, because a
/// Mac receipt has the same name in both builds (decision 5, 2026-12-19). Mac TestFlight testers see neither control and
/// get no incoming navigation; the Mac is tested in Debug builds.
public enum ShowRecorderLinkAvailability {
    /// Where "Open ShowRecorder" is offered.
    public static let openLevel: AvailabilityLevel = .debugAndTestFlight
    /// Where "Get ShowRecorder" is offered. ShowRecorder is on sale, so its product page loads.
    public static let storeLevel: AvailabilityLevel = .debugAndTestFlight
    /// Where an incoming Show link is acted on.
    public static let incomingLevel: AvailabilityLevel = .debugAndTestFlight

    /// Whether "Get ShowRecorder" is offered on the Mac at all. False because ShowRecorder's Mac app isn't on sale yet
    /// (decision 6, 2026-12-19). Change this one line to true when it is. iOS is not affected.
    public static let storeOfferedOnMac = false

    /// What the control shows.
    public enum Control: Equatable, Sendable {
        /// "Open ShowRecorder".
        case open
        /// "Get ShowRecorder".
        case get
        /// Nothing.
        case hidden
    }

    public static func openOn(isDebugBuild: Bool, isTestFlightBuild: Bool) -> Bool {
        openLevel.isOn(isDebugBuild: isDebugBuild, isTestFlightBuild: isTestFlightBuild)
    }

    public static func storeOn(isDebugBuild: Bool, isTestFlightBuild: Bool, isMac: Bool) -> Bool {
        if isMac && !storeOfferedOnMac { return false }
        return storeLevel.isOn(isDebugBuild: isDebugBuild, isTestFlightBuild: isTestFlightBuild)
    }

    public static func incomingOn(isDebugBuild: Bool, isTestFlightBuild: Bool) -> Bool {
        incomingLevel.isOn(isDebugBuild: isDebugBuild, isTestFlightBuild: isTestFlightBuild)
    }

    /// Installed and Open is on: Open. Not installed and the store is on: Get. Anything else: hidden. An installed
    /// ShowRecorder never gets a "Get", even where Open is off.
    public static func decide(installed: Bool, openOn: Bool, storeOn: Bool) -> Control {
        if installed { return openOn ? .open : .hidden }
        return storeOn ? .get : .hidden
    }

    // The answers for the running app. Each is the same for the whole life of an installed build, with or without the
    // internet.

    public static var openOnInThisBuild: Bool {
        openOn(isDebugBuild: isDebugBuild, isTestFlightBuild: TestFlightBuild.isThisBuild)
    }

    public static var storeOnInThisBuild: Bool {
        storeOn(isDebugBuild: isDebugBuild, isTestFlightBuild: TestFlightBuild.isThisBuild, isMac: isMac)
    }

    public static var incomingOnInThisBuild: Bool {
        incomingOn(isDebugBuild: isDebugBuild, isTestFlightBuild: TestFlightBuild.isThisBuild)
    }

    private static var isDebugBuild: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    private static var isMac: Bool {
        #if os(macOS)
        true
        #else
        false
        #endif
    }
}
