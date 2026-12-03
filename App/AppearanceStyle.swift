import Appearance
import SwiftUI

/// ShowKit's Appearance (#67), as ShowRecorder applies it: Dark for a dark room, Sunlight for a bright stage, System
/// following the device. Chosen in Settings and kept under ShowKit's key.
extension AppearanceMode {
    var title: String {
        switch self {
        case .system: "System"
        case .dark: "Dark"
        case .sunlight: "Sunlight"
        }
    }

    /// Dark forces the dark scheme and Sunlight the light one; System follows the device.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .dark: .dark
        case .sunlight: .light
        }
    }

    var footnote: String {
        switch self {
        case .system: "Follows the device's light or dark setting."
        case .dark: "A dark screen for a dark room."
        case .sunlight: "White background, black text and strong colors, for a bright stage or outdoors."
        }
    }
}

/// Applies the chosen appearance to a screen or sheet: the color scheme, the background and the environment value.
struct AppearanceRoot: ViewModifier {
    @AppStorage("appearanceMode") private var mode: AppearanceMode = .system

    func body(content: Content) -> some View {
        content
            .environment(\.appearanceMode, mode)
            .preferredColorScheme(mode.colorScheme)
            .background {
                if mode != .system { Color(Palette.background(mode)).ignoresSafeArea() }
            }
    }
}

extension View {
    func appearanceRoot() -> some View { modifier(AppearanceRoot()) }

    /// At least 44 by 44 pt to hit, the whole area.
    func tapTarget() -> some View {
        frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
    }
}

/// Colors that follow the appearance: Palette's in Dark and Sunlight, the system's in System.
struct Tones {
    let mode: AppearanceMode

    var primary: Color { mode == .system ? .primary : Color(Palette.primaryText(mode)) }
    var secondary: Color { mode == .system ? .secondary : Color(Palette.secondaryText(mode)) }
    var background: Color { mode == .system ? .screenBackground : Color(Palette.background(mode)) }
    /// A quiet chip or button's fill.
    var quietFill: Color { Color.primary.opacity(mode == .sunlight ? 0.12 : 0.1) }
    /// The Marker flag: yellow, or amber in Sunlight, where yellow on white can't be seen.
    var flag: Color { mode == .system ? .yellow : Color(Palette.markerFlag(mode)) }
    /// The preview's blue, readable on the screen's background.
    var info: Color { mode == .sunlight ? Color(Palette.pair(for: .alertInfo, mode: mode).fill) : Color(red: 0.45, green: 0.62, blue: 1) }

    func fill(_ element: Palette.Element) -> Color { Color(Palette.pair(for: element, mode: mode).fill) }
    func text(_ element: Palette.Element) -> Color { Color(Palette.pair(for: element, mode: mode).text) }
}

/// The app's settings (#67): the Mixer and the appearance.
struct SettingsSheet: View {
    let routing: MixerRouting
    @AppStorage("appearanceMode") private var mode: AppearanceMode = .system
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        MixerForm(routing: routing)
                    } label: {
                        LabeledContent("Mixer", value: routing.address.isEmpty ? "None" : routing.address)
                    }
                }
                Section {
                    Picker("Appearance", selection: $mode) {
                        ForEach(AppearanceMode.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Appearance")
                } footer: {
                    Text(mode.footnote)
                }
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .appearanceRoot()
    }
}
