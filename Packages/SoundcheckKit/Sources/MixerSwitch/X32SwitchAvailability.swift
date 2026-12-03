import Foundation
#if canImport(StoreKit)
import StoreKit
#endif

/// Which App Store environment the running build was distributed through.
public enum DistributionEnvironment: String, Sendable, Equatable {
    /// The App Store build.
    case production
    /// A TestFlight build.
    case sandbox
    /// Anything else (Xcode, local testing), or no answer.
    case unknown
}

/// How widely a feature that ships hidden is offered, as in ShowRecorder. Each feature's availability rule names one
/// of these as its `level`; moving the feature up a level, after Eric has tried it on a device, is that one line.
public enum AvailabilityLevel: CaseIterable, Sendable {
    /// Debug builds only.
    case debugOnly
    /// Debug builds, and TestFlight builds, never the App Store build.
    case debugAndTestFlight
    /// Every build.
    case everyone

    /// `environment` is nil when it was never found out; only a sandbox (TestFlight) answer offers a
    /// Debug + TestFlight feature in a Release build.
    public func isOn(isDebugBuild: Bool, environment: DistributionEnvironment?) -> Bool {
        switch self {
        case .debugOnly: isDebugBuild
        case .debugAndTestFlight: isDebugBuild || environment == .sandbox
        case .everyone: true
        }
    }
}

/// Where switching an X32's or M32's inputs to USB (#104) is offered: Debug and TestFlight builds, never the App Store
/// build. It is not yet confirmed on a real X32 or M32; checked against fakes and the simulator scene only. Elsewhere
/// an X32 is never switched: Play says so and lists the USB returns to set by hand.
public enum X32SwitchAvailability {
    /// Where it is offered; moving it up a level is this one line.
    public static let level: AvailabilityLevel = .debugAndTestFlight

    /// Whether the switch is offered, and when it isn't, why, so the app can say so.
    public enum Answer: Equatable, Sendable {
        case on
        /// The App Store build: not offered.
        case notInThisBuild
        /// A Release build that never found out whether it is a TestFlight build: the App Store has to be asked once,
        /// which needs the internet, and a mixer's own network often has none.
        case notChecked
    }

    public static func answer(isDebugBuild: Bool, environment: DistributionEnvironment?) -> Answer {
        if level.isOn(isDebugBuild: isDebugBuild, environment: environment) { return .on }
        return environment == .production ? .notInThisBuild : .notChecked
    }

    public static func isAvailable(isDebugBuild: Bool, environment: DistributionEnvironment?) -> Bool {
        answer(isDebugBuild: isDebugBuild, environment: environment) == .on
    }

    /// The answer for the running app, from what `DistributionCheck.shared` knows so far.
    public static var answerInThisBuild: Answer {
        #if DEBUG
        let isDebugBuild = true
        #else
        let isDebugBuild = false
        #endif
        return answer(isDebugBuild: isDebugBuild, environment: DistributionCheck.shared.environment)
    }
}

/// Finds out which environment this build came from, and remembers the last answer the App Store verified on this
/// device (ShowRecorder #994).
///
/// The answer comes from StoreKit's `AppTransaction`, which may need the internet, and the phone at a gig is often on
/// a mixer's network that has none. So a verified answer is kept in UserDefaults and used when StoreKit can't answer:
/// a TestFlight build opened once with the internet keeps its TestFlight features offline. A build that was never
/// checked has none of them, and the app says why instead of hiding it (`X32SwitchAvailability.Answer.notChecked`).
/// Whether `AppTransaction` answers offline from its own cache is not known here; this doesn't depend on it.
public final class DistributionCheck: @unchecked Sendable {
    public static let shared = DistributionCheck(
        load: { UserDefaults.standard.string(forKey: key) },
        save: { UserDefaults.standard.set($0, forKey: key) })

    private static let key = "distributionEnvironment"

    private let lock = NSLock()
    private var value: DistributionEnvironment?
    private let save: @Sendable (String) -> Void

    /// `load` reads the answer kept on the device and `save` keeps one: UserDefaults in the app, memory in tests.
    init(load: @Sendable () -> String?, save: @escaping @Sendable (String) -> Void) {
        value = load().flatMap(DistributionEnvironment.init(rawValue:)).flatMap { $0 == .unknown ? nil : $0 }
        self.save = save
    }

    /// The last verified environment, from this launch or an earlier one; nil when none was ever verified.
    public var environment: DistributionEnvironment? { lock.withLock { value } }

    /// Takes a fresh answer and returns the environment kept. A verified answer (`production` or `sandbox`) always
    /// replaces what was kept, and is saved. A failed or unverified one (`unknown`) changes nothing, so it never turns
    /// TestFlight features on, and never turns them off after a verified answer.
    @discardableResult
    func remember(_ fresh: DistributionEnvironment) -> DistributionEnvironment {
        lock.withLock {
            if fresh != .unknown {
                value = fresh
                save(fresh.rawValue)
            }
            return value ?? .unknown
        }
    }

    /// Asks StoreKit which environment this build came from, and remembers a verified answer. Debug builds don't ask:
    /// every hidden feature is on there, and a build from Xcode has no App Store receipt to check.
    @discardableResult
    public func resolve() async -> DistributionEnvironment {
        #if DEBUG
        return remember(.unknown)
        #else
        return remember(await Self.currentEnvironment())
        #endif
    }

    private static func currentEnvironment() async -> DistributionEnvironment {
        #if canImport(StoreKit)
        guard case .verified(let transaction) = try? await AppTransaction.shared else { return .unknown }
        switch transaction.environment {
        case .production: return .production
        case .sandbox: return .sandbox
        default: return .unknown
        }
        #else
        return .unknown
        #endif
    }
}
