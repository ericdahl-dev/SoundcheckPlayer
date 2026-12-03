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

/// Whether the running build came from TestFlight, read from the name of the App Store receipt the system keeps for
/// the app: "sandboxReceipt" for a TestFlight build (and one installed from Xcode), "receipt" for the App Store build.
///
/// ShowRecorder asks StoreKit's `AppTransaction` instead, which can need the internet (ShowRecorder #994), and the
/// phone at a gig is often on a mixer's network that has none. The receipt's name needs no request at all, so the
/// answer is there at once and offline, and this app still makes no internet request. Its limits: Apple marks
/// `appStoreReceiptURL` as deprecated, and this has not been checked in a real TestFlight build yet; and a Mac's
/// receipt has the same name in both builds, so on a Mac only a Debug build counts. Where the name isn't the
/// TestFlight one, a TestFlight feature is simply not offered, and what the app says in its place stays true.
public enum TestFlightBuild {
    /// The receipt's file name in a TestFlight build.
    static let receiptName = "sandboxReceipt"

    /// Whether a receipt of this name is a TestFlight build's. No receipt, no TestFlight.
    public static func reads(receiptName: String?) -> Bool {
        receiptName == Self.receiptName
    }

    public static var isThisBuild: Bool {
        #if os(iOS)
        reads(receiptName: Bundle.main.appStoreReceiptURL?.lastPathComponent)
        #else
        false
        #endif
    }
}
