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

extension View {
    /// Tells the list that this screen, such as the player screen, is showing, so a Show link never moves it. Each
    /// screen counts under its own ID, inserted when it appears and removed when it goes, so the order in which one
    /// screen's appear and another's disappear arrive doesn't matter.
    func countsAsOpenWhileShown() -> some View {
        modifier(CountsAsOpenWhileShown())
    }
}

private struct CountsAsOpenWhileShown: ViewModifier {
    @Environment(OpenSheets.self) private var sheets: OpenSheets?
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { sheets?.set(id, open: true) }
            .onDisappear { sheets?.set(id, open: false) }
    }
}

/// What a Show link's banner asks the list to do. The list does it, since only the list holds the path and the
/// folder pickers.
enum ShowLinkAction: Equatable {
    case showTakes(String)
    case changeFolder
    case chooseOtherCopy
}

/// The one message a Show link leaves (Eric's review, 2026-12-20): a newer link replaces it, and every screen shows it
/// in the slot RestoreBanner uses, so it never covers the navigation bar. The list sets it and does what it asks.
@MainActor
@Observable
final class ShowLinkCenter {
    /// The outcome to show: `.offer`, `.malformedNote`, `.notFound` or `.waitingForFolder`. Nil shows nothing.
    private(set) var message: ShowLinkOutcome?
    /// The chosen folder's name, for "not found".
    private(set) var folderName: String?
    /// Which Copy the folder lacks, for the "Also use ShowRecorder's Drive folder" button.
    private(set) var missingDrive = false
    /// What a banner button asked for, for the list to do and clear.
    var action: ShowLinkAction?

    func show(_ message: ShowLinkOutcome, folderName: String?, missingDrive: Bool) {
        self.message = message
        self.folderName = folderName
        self.missingDrive = missingDrive
        if let line = line { AccessibilityNotification.Announcement(line).post() }
    }

    func clear() { message = nil }

    func perform(_ action: ShowLinkAction) {
        message = nil
        self.action = action
    }

    /// The message's line, as shown and announced.
    var line: String? {
        guard let message else { return nil }
        return switch message {
        case .offer(let name): ShowLinkWording.sent(name: name)
        case .malformedNote: ShowLinkWording.malformed
        case .notFound(let name, _): ShowLinkWording.notFound(name: name, folder: folderName)
        case .waitingForFolder(let name): ShowLinkWording.waitingForFolder(name: name)
        case .nothing, .open: nil
        }
    }
}

/// The Show link's message, in the alert slot of the list, a Show's Take list and the player screen, and at the top of
/// a sheet. Two rows: the icon, the text and Close (the icon and Close above the text at the accessibility sizes); then
/// its action, at least 44 pt high. Nothing has a fixed width, so the banner stays within the screen.
///
/// Its text size stops at a cap (`typeCap`), since it is a passing note drawn over or above the screen: on the list and
/// in sheets AX1 (XXXL on a landscape iPhone), so its height is bounded and its buttons stay on the screen at the
/// largest sizes; on the player XXXL (Large on a landscape iPhone), so it fits the room above the transport.
///
/// On the list and in sheets text wraps rather than being cut (the name and folder are capped by `displayName`). On the
/// player (`maxLines` set) the banner fits the height it is given instead: the action keeps its full height and is laid
/// out first, and the text takes what is left, the name at most `maxLines` lines, cut at its tail.
/// Names are shown with `Text(verbatim:)`, never read as Markdown, and cleaned by `ShowLinkWording.displayName`.
struct ShowLinkMessageView: View {
    /// The most lines the name takes before its tail is cut. Nil, on the list and in sheets, wraps without a limit and
    /// the banner takes its natural height; set, on the player (3), the banner fits the height it is offered.
    var maxLines: Int?
    /// In a sheet, an action closes the sheet first, so what it opens isn't hidden under it.
    var inSheet = false
    @Environment(ShowLinkCenter.self) private var center: ShowLinkCenter?
    @Environment(\.appearanceMode) private var mode
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// Fits the height it is offered (the player) rather than taking its natural height.
    private var fitsOffer: Bool { maxLines != nil }

    /// The largest text size the banner uses. The player's room above the transport is about 195 to 217 pt high
    /// (Simulator, #206), and on a landscape iPhone a 216 pt wide column with 178 pt above the transport: XXXL keeps the
    /// icon beside the text and the action on one line there, and Large on the landscape iPhone leaves room for the name
    /// over the action. Elsewhere AX1 (XXXL on a landscape iPhone) bounds the "not found" note: by estimate, not yet
    /// measured, the longest (a 60-character name and folder, the hint, every button and note) stays within the room
    /// under an iPhone 17 Pro's navigation bar, about 610 of 700 pt in portrait and 320 of 335 pt in landscape.
    private var typeCap: DynamicTypeSize {
        let compactHeight = verticalSizeClass == .compact
        if fitsOffer { return compactHeight ? .large : .xxxLarge }
        return compactHeight ? .xxxLarge : .accessibility1
    }

    var body: some View {
        if let center, let message = center.message, let line = center.line {
            let tones = Tones(mode: mode)
            let cap = typeCap
            // At accessibility text sizes the icon and Close sit in a row of their own above the text, so the text has the
            // whole width; otherwise the icon sits beside it. Either way nothing here has a width of its own. The size
            // read here is uncapped, so the cap is applied to it too.
            let stacked = min(dynamicTypeSize, cap).isAccessibilitySize
            VStack(alignment: .leading, spacing: 8) {
                // Each row takes its natural height, never more: on the Mac a flexible child had stretched the first row,
                // leaving a gap above the button. On the player the text row may take less, and cuts its text.
                if stacked {
                    HStack(alignment: .top, spacing: 8) {
                        iconView(message)
                        Spacer(minLength: 0)
                        closeButton(center)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    messageText(message, line: line)
                } else {
                    HStack(alignment: .top, spacing: 8) {
                        iconView(message)
                        messageText(message, line: line)
                        closeButton(center)
                    }
                    .fixedSize(horizontal: false, vertical: !fitsOffer)
                }
                if let next = button(message, center: center) {
                    Button {
                        if inSheet { dismiss() }
                        center.perform(next.action)
                    } label: {
                        // The 44 pt is on the label, inside the Button, so the whole height taps; a frame outside the
                        // Button only adds space around it. Regular size, since the label sets the height now. It wraps
                        // at large text sizes instead of pushing the banner past the screen's edges.
                        Text(next.title).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                            .frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.bordered)
                    .tint(tones.text(.alertInfo))
                    // Laid out first and never squeezed, so on the player the text gives way, not the action.
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
                }
            }
            .foregroundStyle(tones.text(.alertInfo))
            .padding(.leading, 12)
            .padding(.bottom, 8)
            .fixedSize(horizontal: false, vertical: !fitsOffer)
            .frame(maxWidth: 640, alignment: .leading)
            .background(tones.fill(.alertInfo), in: RoundedRectangle(cornerRadius: 10))
            .dynamicTypeSize(...cap)
        }
    }

    private func iconView(_ message: ShowLinkOutcome) -> some View {
        Image(systemName: icon(message)).accessibilityHidden(true).padding(.top, 12)
    }

    private func closeButton(_ center: ShowLinkCenter) -> some View {
        Button { center.clear() } label: { Image(systemName: "xmark").tapTarget() }
            .buttonStyle(.borderless)
            .accessibilityLabel("Close")
    }

    /// The message's text. A Show sent by ShowRecorder has the Show's name first, wrapping (it is capped at 60
    /// characters), and "From ShowRecorder" under it in a smaller style, so a long name is never cut by the app's name in
    /// front of it. The same layout at every size. VoiceOver reads one sentence, the line. On the player the name is
    /// sized first and stops at `maxLines`; the smaller line under it gives way first, to one line (two for the hint).
    @ViewBuilder
    private func messageText(_ message: ShowLinkOutcome, line: String) -> some View {
        let natural = !fitsOffer
        VStack(alignment: .leading, spacing: 4) {
            if case .offer(let name) = message {
                Text(verbatim: ShowLinkWording.displayName(name)).font(.callout.weight(.medium))
                    .multilineTextAlignment(.leading).lineLimit(maxLines).truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: natural)
                    .layoutPriority(1)
                Text(verbatim: ShowLinkWording.fromShowRecorder).font(.footnote).foregroundStyle(.secondary)
                    .lineLimit(natural ? nil : 1)
                    .fixedSize(horizontal: false, vertical: natural)
            } else {
                Text(verbatim: line).font(.callout.weight(.medium)).lineLimit(maxLines).truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: natural)
                    .layoutPriority(1)
                if case .notFound(_, .chooseShowRecorderFolder) = message {
                    Text(verbatim: Self.showRecorderHint).font(.footnote)
                        .lineLimit(natural ? nil : 2)
                        .fixedSize(horizontal: false, vertical: natural)
                }
            }
        }
        .padding(.top, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(line)
    }

    /// A warning for a link that can't be followed; a link for a Show sent; a folder for one waiting on a folder.
    private func icon(_ message: ShowLinkOutcome) -> String {
        switch message {
        case .malformedNote, .notFound: "exclamationmark.triangle.fill"
        case .waitingForFolder: "folder"
        default: "link"
        }
    }

    private func button(_ message: ShowLinkOutcome, center: ShowLinkCenter) -> (title: String, action: ShowLinkAction)? {
        switch message {
        case .offer(let name):
            return (ShowLinkWording.showItsTakes, ShowLinkAction.showTakes(name))
        case .notFound(_, let next):
            let action: ShowLinkAction = next == .chooseOtherCopy ? .chooseOtherCopy : .changeFolder
            return (ShowLinkWording.nextStep(next, missingDrive: center.missingDrive), action)
        default:
            return nil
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

extension View {
    /// The Show link's message at the top of a sheet, so a link that comes while Settings or another sheet is open is
    /// seen there and not only after the sheet closes. Its action closes the sheet first.
    func showLinkMessageInSheet() -> some View {
        VStack(spacing: 0) {
            ShowLinkMessageView(inSheet: true).padding([.horizontal, .top])
            self
        }
    }
}
