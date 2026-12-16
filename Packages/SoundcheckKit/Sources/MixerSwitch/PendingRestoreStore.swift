#if canImport(MixerLink)
import Foundation
import MixerLink

/// Where the app keeps the Restore record between launches: its bytes in UserDefaults, as ShowKit's Input Switch
/// module hands them over (#121). The key is the one the app has saved its pending switch under since #8, and the
/// module's stored form is that switch's JSON, so a switch saved by an earlier build still loads and restores after
/// an update.
@MainActor
public struct PendingRestoreStore: InputSwitchStore {
    /// Never rename it: a switch waiting for its Restore is saved under this name.
    public static let key = "pendingRestore"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> Data? { defaults.data(forKey: Self.key) }

    public func save(_ record: Data) { defaults.set(record, forKey: Self.key) }

    public func clear() { defaults.removeObject(forKey: Self.key) }
}
#endif
