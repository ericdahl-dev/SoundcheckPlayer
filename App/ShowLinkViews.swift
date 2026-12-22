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
/// largest sizes; on the player XXXL (Large on a landscape iPhone, whose narrow column fits no more), so it fits the
/// room above the transport.
///
/// On the list and in sheets text wraps rather than being cut (the name and folder are capped by `displayName`). On the
/// player (`maxLines` set) the banner fits the height it is given instead: the action keeps its full height and is laid
/// out first, and the text takes what is left, the name at most `maxLines` lines, cut at its tail only when nothing
/// whole fits (`messageText`).
/// Names are shown with `Text(verbatim:)`, never read as Markdown, and cleaned by `ShowLinkWording.displayName`.
struct ShowLinkMessageView: View {
    /// For the "Open ShowRecorder" button on a "not found" note (ob2, 2026-12-20). Nil in a sheet, which has no player,
    /// and on the player screen, whose banner has no room for it (Eric, 2026-12-20, choice A).
    var player: Player?
    /// The most lines a Show sent's name takes, and the most a cut line takes (`messageText`). Nil, on the list and in
    /// sheets, wraps without a limit and the banner takes its natural height; set, on the player (3), the banner fits
    /// the height it is offered.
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

    /// The player's banner on a landscape iPhone, in the 216 pt column above the transport (iPhone SE and iPhone 17 Pro
    /// alike). There the text beside Close had about 110 pt, so the Show's or folder's name was cut (Simulator, #206,
    /// 587cb2d): the banner leaves out its icon, which VoiceOver never read, and shortens a long action
    /// (`ShowLinkWording.nextStep(_:missingDrive:short:)`), so the note's line has more room: short
    /// names show whole, while a long Show or folder name can still be cut at its tail.
    private var narrowPlayer: Bool { fitsOffer && verticalSizeClass == .compact }

    /// The largest text size the banner uses.
    ///
    /// On the player the banner is at least Close's 44 pt row, 8 pt, the action, and 8 pt, plus the 8 pt the player
    /// leaves under it to clear the transport (`PlayerScreen.linkBanner`); the text row can shrink to Close's height
    /// (`messageText`), so it fits wherever the action does. Estimates (Simulator, #206): the room above the transport
    /// is about 141 pt in portrait for a Take with no Markers (195 with Markers, more at larger sizes). Portrait, XXXL:
    /// the longest action ("Also use ShowRecorder's Device folder") takes 2 lines, a 72 pt button, so at least 140 pt
    /// with the padding, 1 pt inside 141.
    ///
    /// A landscape iPhone's 216 pt column gives the banner about 152 pt (measured on an iPhone SE, 587cb2d): 12 pt over
    /// the text, a one-line action of about 58 pt, and 8 pt between, which leaves room for 3 lines of text and no more.
    /// At XXL a 3-line note cut the Show's name ("Friday Night Residency at the Blue H..."), so the cap there is Large,
    /// where the offer's name was measured whole in 3 lines beside the icon (`narrowPlayer`). The not-found line
    /// ("Couldn't find "Nope" in ShowRecorder Drive.") needs 4 lines even at Large: it shows whole where they fit and
    /// in its shorter wording where they don't (`messageText`).
    ///
    /// Elsewhere AX1 (XXXL on a landscape iPhone) bounds the "not found" note: by estimate, not yet measured, the longest
    /// (a 60-character name and folder, the hint, every button and note) stays within the room under an iPhone 17 Pro's
    /// navigation bar, about 610 of 700 pt in portrait and 320 of 335 pt in landscape.
    private var typeCap: DynamicTypeSize {
        let compactHeight = verticalSizeClass == .compact
        if fitsOffer { return compactHeight ? .large : .xxxLarge }
        return compactHeight ? .xxxLarge : .accessibility1
    }

    /// At accessibility text sizes (after the cap) the icon and Close sit above the text.
    private var isStacked: Bool { min(dynamicTypeSize, typeCap).isAccessibilitySize }

    var body: some View {
        if let center, let message = center.message, let line = center.line {
            let tones = Tones(mode: mode)
            let cap = typeCap
            // At accessibility text sizes the icon and Close sit in a row of their own above the text, so the text has the
            // whole width; otherwise the icon sits beside it. Either way nothing here has a width of its own. The size
            // read here is uncapped, so the cap is applied to it too.
            let stacked = isStacked
            VStack(alignment: .leading, spacing: 8) {
                // Each row takes its natural height, never more: on the Mac a flexible child had stretched the first row,
                // leaving a gap above the button. On the player the text row may take less, and cuts its text.
                if stacked {
                    HStack(alignment: .top, spacing: 8) {
                        iconView(message)
                        Spacer(minLength: 0)
                        closeButton(center).accessibilitySortPriority(1)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    // VoiceOver reads the message, then the actions, then Close (the sort priorities, 3, 2, 1).
                    messageText(message, line: line).accessibilitySortPriority(3)
                } else {
                    HStack(alignment: .top, spacing: 8) {
                        // Left out in the narrow column, so the note's line has its width (`narrowPlayer`).
                        if !narrowPlayer { iconView(message) }
                        messageText(message, line: line)
                        closeButton(center)
                    }
                    .fixedSize(horizontal: false, vertical: !fitsOffer)
                }
                if let next = button(message, center: center) {
                    // Side by side when they fit, else one under the other; always one under the other at the
                    // accessibility text sizes (after the cap), where each button may wrap. One set of buttons either
                    // way, so the store note inside ShowRecorderButton outlives a change of arrangement.
                    ShowLinkActionsLayout(column: stacked) { actions(next, center: center, tones: tones) }
                    // Laid out first and never squeezed, so on the player the text gives way, not the actions.
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
                    .accessibilitySortPriority(stacked ? 2 : 0)
                }
            }
            .accessibilityElement(children: .contain)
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
            .accessibilityLabel("Close ShowRecorder note")
            .accessibilityShowsLargeContentViewer()
    }

    /// The message's text. A Show sent by ShowRecorder has the Show's name first, wrapping (it is capped at 60
    /// characters), and "From ShowRecorder" under it in a smaller style, so a long name is never cut by the app's name in
    /// front of it. The same layout at every size. VoiceOver reads one sentence, the line.
    ///
    /// On the player the text never grows past the height left after the action (Eric: nothing draws over the meters
    /// or the header). It tries, in order: the line with the smaller line under it, both whole; the line alone, whole;
    /// for "not found", its shorter line (`ShowLinkWording.notFoundShort`), whole; and last the shortest line there is,
    /// cut at its tail to the height it is given (at most `maxLines` lines). A Show sent keeps its name to `maxLines`
    /// lines in every candidate; any other line is whole in as many lines as fit. Only the last can be cut, and it
    /// always fits, so the Show's and folder's names show whole whenever there is room for them; a long one can still
    /// be cut at its tail. In a landscape iPhone's narrow column the full "not found" line takes 4 lines, and an iPhone
    /// SE and an iPhone 17 Pro both show the shorter line, whole in 3 lines; a 60-character name is cut with an ellipsis
    /// within 3 lines (Simulator, #206, e7569a9). VoiceOver reads the full line.
    /// The text has no state, so its arrangements can be copies.
    @ViewBuilder
    private func messageText(_ message: ShowLinkOutcome, line: String) -> some View {
        Group {
            if fitsOffer {
                let short = shortLine(message)
                ViewThatFits(in: .vertical) {
                    textLines(message, line: line, secondary: true, cut: false)
                    textLines(message, line: line, secondary: false, cut: false)
                    if let short { textLines(message, line: short, secondary: false, cut: false) }
                    textLines(message, line: short ?? line, secondary: false, cut: true)
                }
            } else {
                textLines(message, line: line, secondary: true, cut: false)
            }
        }
        .padding(.top, 12)
        // The stacked layout has no Close beside the text, so its trailing edge gets the leading edge's 12 pt.
        .padding(.trailing, isStacked ? 12 : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        // The hint under a "not found" note is read too, whether or not it fits on screen.
        .accessibilityLabel(hasHint(message) ? "\(line) \(Self.showRecorderHint)" : line)
    }

    /// The "not found" line in fewer words, tried on the player before the line is cut. Nil for any other message.
    private func shortLine(_ message: ShowLinkOutcome) -> String? {
        guard case .notFound(let name, _) = message else { return nil }
        return ShowLinkWording.notFoundShort(name: name, folder: center?.folderName)
    }

    private func hasHint(_ message: ShowLinkOutcome) -> Bool {
        if case .notFound(_, .chooseShowRecorderFolder) = message { true } else { false }
    }

    /// The text's lines, with or without the smaller line under the first ("From ShowRecorder" or the hint). With `cut`
    /// false they take their full height (a Show sent's name at most `maxLines` lines, any other line whole), so
    /// `ViewThatFits` takes them only when they fit; with `cut` true the first line takes the height it is given, at
    /// most `maxLines` lines, cut at its tail.
    private func textLines(_ message: ShowLinkOutcome, line: String, secondary: Bool, cut: Bool) -> some View {
        let full = !cut
        let tones = Tones(mode: mode)
        return VStack(alignment: .leading, spacing: 4) {
            if case .offer(let name) = message {
                // The candidates, in the order tried: the name with the source line, then the name alone.
                let lines = ShowLinkWording.offerCandidates(name: name)[secondary ? 0 : 1]
                Text(verbatim: lines[0]).font(.callout.weight(.medium))
                    .multilineTextAlignment(.leading).lineLimit(maxLines).truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: full)
                    .layoutPriority(1)
                if lines.count > 1 {
                    // The banner's own text color, a little lighter (6.4:1 on the Dark and System fill, 9.3:1 on
                    // Sunlight's; `.secondary` was dimmer). It wraps, and is never cut: whole or not shown.
                    Text(verbatim: lines[1]).font(.footnote).foregroundStyle(tones.text(.alertInfo).opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                // Whole means whole: a line limit here would cut a "whole" candidate and let it fit, so only the cut
                // one has it ("Couldn't find "Nope" in ShowRecorder Dri..." on a landscape iPhone, #206, ffed94d).
                Text(verbatim: line).font(.callout.weight(.medium)).lineLimit(cut ? maxLines : nil)
                    .truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: full)
                    .layoutPriority(1)
                if secondary, case .notFound(_, .chooseShowRecorderFolder) = message {
                    // Whole or not shown, like "From ShowRecorder"; VoiceOver reads it either way.
                    Text(verbatim: Self.showRecorderHint).font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder
    private func actions(_ next: (title: String, fullTitle: String, action: ShowLinkAction), center: ShowLinkCenter,
                         tones: Tones) -> some View {
        Button {
            if inSheet { dismiss() }
            center.perform(next.action)
        } label: {
            // The 44 pt is on the label, inside the Button, so the whole height taps; a frame outside the Button only
            // adds space around it. Regular size, since the label sets the height now. It wraps at large text sizes
            // instead of pushing the banner past the screen's edges.
            Text(next.title).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44).contentShape(Rectangle())
        }
        // The label is the visible title (WCAG 2.5.3); a shortened title (`narrowPlayer`) gets its full wording as the
        // hint, and Voice Control answers to either.
        .accessibilityLabel(next.title)
        .accessibilityHint(next.title == next.fullTitle ? "" : next.fullTitle)
        .accessibilityInputLabels(next.title == next.fullTitle ? [next.title] : [next.title, next.fullTitle])
        .buttonStyle(.bordered)
        .tint(tones.text(.alertInfo))
        // Its text size is capped, so a long press shows it larger.
        .accessibilityShowsLargeContentViewer()
        // A Show ShowRecorder sent that isn't here: ShowRecorder itself is one more next step.
        if case .notFound? = center.message, let player {
            // Not fixedSize as a whole: the store failure note under the button has to wrap to the banner's width.
            // On a landscape iPhone each note under it takes one line (VoiceOver still reads it all), so the list's
            // banner stays within the screen's height.
            ShowRecorderButton(player: player, noteLines: verticalSizeClass == .compact ? 1 : nil)
                .font(.callout.weight(.medium)).tint(tones.text(.alertInfo))
        }
    }

    /// A warning for a link that can't be followed; a link for a Show sent; a folder for one waiting on a folder.
    private func icon(_ message: ShowLinkOutcome) -> String {
        switch message {
        case .malformedNote, .notFound: "exclamationmark.triangle.fill"
        case .waitingForFolder: "folder"
        default: "link"
        }
    }

    /// The action's title as shown, its full wording (the same unless shortened for the narrow column), and what it does.
    private func button(_ message: ShowLinkOutcome, center: ShowLinkCenter)
        -> (title: String, fullTitle: String, action: ShowLinkAction)? {
        switch message {
        case .offer(let name):
            return (ShowLinkWording.showItsTakes, ShowLinkWording.showItsTakes, ShowLinkAction.showTakes(name))
        case .notFound(_, let next):
            let action: ShowLinkAction = next == .chooseOtherCopy ? .chooseOtherCopy : .changeFolder
            let full = ShowLinkWording.nextStep(next, missingDrive: center.missingDrive)
            return (ShowLinkWording.nextStep(next, missingDrive: center.missingDrive, short: narrowPlayer), full, action)
        case .waitingForFolder:
            // The same folder picker as "Change folder".
            return (ShowLinkWording.chooseFolder, ShowLinkWording.chooseFolder, ShowLinkAction.changeFolder)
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

/// The banner's buttons in a row, top-aligned, when their natural widths fit the width offered, else in a column, where
/// each is offered the banner's width, free to wrap, and placed at its own natural width at the leading edge. Unlike
/// `ViewThatFits`, which builds a copy of its content for each arrangement, the buttons exist once, so state inside one
/// (ShowRecorderButton's "Couldn't open the App Store" note) is kept when the arrangement changes.
struct ShowLinkActionsLayout: Layout {
    /// Always a column, as at the accessibility text sizes.
    var column = false
    var rowSpacing: CGFloat = 12
    var columnSpacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let shown = subviews.filter { $0.sizeThatFits(.unspecified) != .zero }
        if let row = rowSizes(shown, width: proposal.width) {
            return CGSize(width: row.map(\.width).reduce(0, +) + rowSpacing * CGFloat(max(row.count - 1, 0)),
                          height: row.map(\.height).max() ?? 0)
        }
        let sizes = shown.map { $0.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)) }
        return CGSize(width: proposal.width ?? sizes.map(\.width).max() ?? 0,
                      height: sizes.map(\.height).reduce(0, +) + columnSpacing * CGFloat(max(sizes.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let shown = subviews.filter { $0.sizeThatFits(.unspecified) != .zero }
        if let row = rowSizes(shown, width: bounds.width) {
            var x = bounds.minX
            for (subview, size) in zip(shown, row) {
                // At the row's top, not centered: a button with a note under it (ShowRecorderButton's pause or App Store
                // note) is taller, and centering moved the button beside it down from its neighbor.
                subview.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(size))
                x += size.width + rowSpacing
            }
            return
        }
        var y = bounds.minY
        for subview in shown {
            let width = ProposedViewSize(width: bounds.width, height: nil)
            let height = subview.sizeThatFits(width).height
            subview.place(at: CGPoint(x: bounds.minX, y: y), proposal: ProposedViewSize(width: bounds.width, height: height))
            y += height + columnSpacing
        }
    }

    /// The buttons' natural sizes when they fit side by side in `width`, else nil.
    private func rowSizes(_ shown: [LayoutSubview], width: CGFloat?) -> [CGSize]? {
        guard !column else { return nil }
        let sizes = shown.map { $0.sizeThatFits(.unspecified) }
        guard let width else { return sizes }
        let total = sizes.map(\.width).reduce(0, +) + rowSpacing * CGFloat(max(sizes.count - 1, 0))
        return total <= width ? sizes : nil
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
