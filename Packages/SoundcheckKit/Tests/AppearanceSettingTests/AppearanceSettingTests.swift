import Appearance
import Foundation
import Testing

/// SoundcheckPlayer reads its Appearance setting through ShowKit since 0.7.0 (ShowKit#34). Before that, Settings kept it
/// with its own `@AppStorage("appearanceMode")`, which wrote the mode's raw value as a string. A choice saved by an
/// older build must read back as the same choice, and Settings must show the same names and footnotes as before.
@Suite("Appearance setting")
struct AppearanceSettingTests {
    /// A fresh, empty defaults domain per test, removed afterward.
    private static func withDefaults(_ body: (UserDefaults) throws -> Void) rethrows {
        let name = "SoundcheckKit.AppearanceSettingTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    @Test("A choice an older SoundcheckPlayer stored reads back as the same choice", arguments: [
        ("system", AppearanceMode.system), ("dark", .dark), ("sunlight", .sunlight),
    ])
    func storedByOlderBuilds(raw: String, mode: AppearanceMode) {
        Self.withDefaults { defaults in
            // Exactly what `@AppStorage("appearanceMode") var mode: AppearanceMode` wrote.
            defaults.set(raw, forKey: "appearanceMode")
            #expect(AppearanceMode.load(from: defaults) == mode)
        }
    }

    @Test("Settings names and explains each mode as SoundcheckPlayer did before ShowKit owned the wording")
    func wording() {
        #expect(AppearanceMode.allCases.map(\.title) == ["System", "Dark", "Sunlight"])
        #expect(AppearanceMode.system.footnote == "Follows the device's light or dark setting.")
        #expect(AppearanceMode.dark.footnote == "A dark screen for a dark room.")
        #expect(AppearanceMode.sunlight.footnote == "White background, black text and strong colors, for a bright stage or outdoors.")
    }
}

#if canImport(SwiftUI)
import SwiftUI

@Suite("Appearance setting in SwiftUI")
@MainActor
struct AppearanceSettingSwiftUITests {
    @Test("Settings' @AppearanceSetting reads a choice the old @AppStorage stored", arguments: [
        ("system", AppearanceMode.system), ("dark", .dark), ("sunlight", .sunlight),
    ])
    func readsTheOldSetting(raw: String, mode: AppearanceMode) {
        let name = "SoundcheckKit.AppearanceSettingSwiftUITests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        // What SoundcheckPlayer's Settings wrote before 0.7.0.
        AppStorage<AppearanceMode>(wrappedValue: .system, "appearanceMode", store: defaults).wrappedValue = mode
        #expect(defaults.string(forKey: "appearanceMode") == raw)
        #expect(AppearanceSetting(store: defaults).wrappedValue == mode)
    }

    @Test("Dark forces the dark scheme and Sunlight the light one; System follows the device")
    func colorSchemes() {
        #expect(AppearanceMode.system.colorScheme == nil)
        #expect(AppearanceMode.dark.colorScheme == .dark)
        #expect(AppearanceMode.sunlight.colorScheme == .light)
    }
}
#endif
