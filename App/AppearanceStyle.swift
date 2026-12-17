import Appearance
import SwiftUI

extension View {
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
    @AppearanceSetting private var mode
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
            .formStyle(.grouped)
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .appearanceRoot()
    }
}

#if os(macOS)
/// A filled button for a banner, in the banner's own colors whether or not the window is active.
struct FilledBannerButtonStyle: ButtonStyle {
    let fill: Color
    let label: Color

    func makeBody(configuration: Configuration) -> some View {
        FilledLabel(configuration: configuration, fill: fill, label: label)
    }

    private struct FilledLabel: View {
        let configuration: Configuration
        let fill: Color
        let label: Color
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.callout.weight(.semibold))
                .foregroundStyle(label)
                .padding(.horizontal, 12)
                .background(fill, in: RoundedRectangle(cornerRadius: 6))
                .opacity(configuration.isPressed ? 0.75 : isEnabled ? 1 : 0.5)
                .contentShape(Rectangle())
        }
    }
}
#endif
