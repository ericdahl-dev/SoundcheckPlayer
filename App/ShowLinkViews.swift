import Appearance
import Observation
import ShowLink
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// A Show on the navigation path, by its listed folder name. ShowKit's `ShowSummary` isn't Hashable, so the path holds
/// the name and the destination looks the Show up in the library again.
struct ShowRoute: Hashable {
    let name: String
}

/// Which sheets, pickers and dialogs are open below the list, so a Show link knows not to move the screen under them
/// (decision 1). Each one reports itself with `countsAsOpen`.
@MainActor
@Observable
final class OpenSheets {
    private var open: Set<UUID> = []

    var isAnyOpen: Bool { !open.isEmpty }

    func set(_ id: UUID, open isOpen: Bool) {
        if isOpen { open.insert(id) } else { open.remove(id) }
    }
}

extension View {
    /// Tells the list that this sheet, picker or dialog is open. Outside the list (the Debug preview), it does nothing.
    func countsAsOpen(_ isOpen: Bool) -> some View {
        modifier(CountsAsOpen(isOpen: isOpen))
    }
}

private struct CountsAsOpen: ViewModifier {
    let isOpen: Bool
    @Environment(OpenSheets.self) private var sheets: OpenSheets?
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onChange(of: isOpen, initial: true) { _, isOpen in sheets?.set(id, open: isOpen) }
            .onDisappear { sheets?.set(id, open: false) }
    }
}

/// A Show link's note at the top of the list: the link couldn't be read, its Show isn't here, or ShowRecorder's Shows
/// aren't in this folder. It never repeats the link's text; a Show's name is shown verbatim, never read as Markdown.
struct ShowLinkNoteSection: View {
    let note: ShowLinkOutcome
    let folderName: String?
    let changeFolder: () -> Void
    let close: () -> Void

    var body: some View {
        Section {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: line).foregroundStyle(.secondary)
                Spacer(minLength: 4)
                Button(action: close) { Image(systemName: "xmark").tapTarget() }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Close")
            }
            if note == .showRecorderHint {
                Button("Change folder", action: changeFolder)
            }
        }
    }

    private var line: String {
        switch note {
        case .malformedNote: ShowLinkWording.malformed
        case .notFound(let name): ShowLinkWording.notFound(name: name, folder: folderName)
        default: Self.showRecorderHint
        }
    }

    private static var showRecorderHint: String {
        #if os(macOS)
        return ShowLinkWording.showRecorderHint(onMac: true, onPad: false)
        #else
        return ShowLinkWording.showRecorderHint(onMac: false, onPad: UIDevice.current.userInterfaceIdiom == .pad)
        #endif
    }
}

/// The Show ShowRecorder sent while something plays or is open (decision 1): playback and screens stay as they are
/// until the operator asks for its Takes.
struct ShowLinkBanner: View {
    let name: String
    let show: () -> Void
    let close: () -> Void
    @Environment(\.appearanceMode) private var mode

    var body: some View {
        let tones = Tones(mode: mode)
        HStack(spacing: 8) {
            Image(systemName: "link").accessibilityHidden(true)
            Text(verbatim: ShowLinkWording.sent(name: name))
                .font(.callout.weight(.medium))
                .lineLimit(2)
            Spacer(minLength: 4)
            Button(ShowLinkWording.showItsTakes, action: show)
                .buttonStyle(.bordered)
                .tint(tones.text(.alertInfo))
            Button(action: close) { Image(systemName: "xmark").tapTarget() }
                .buttonStyle(.borderless)
                .accessibilityLabel("Close")
        }
        .foregroundStyle(tones.text(.alertInfo))
        .padding(.horizontal, 12)
        .frame(minHeight: 56)
        .background(tones.fill(.alertInfo), in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
    }
}
