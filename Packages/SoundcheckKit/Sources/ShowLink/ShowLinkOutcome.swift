/// What the app does with a Show link, once it has read its folder again. None of these plays, switches the Mixer,
/// changes a setting or writes anything: a link only ever shows something.
public enum ShowLinkOutcome: Equatable, Sendable {
    /// Nothing beyond coming to the front: the link is off in this build, asks for no Show, or can't be read before a
    /// folder is chosen.
    case nothing
    /// No folder chosen yet (Eric, 2026-12-20): the app keeps the Show's name in memory, never on disk, says
    /// `ShowLinkWording.waitingForFolder`, and asks again with the same request once a folder is chosen. A newer link
    /// replaces it.
    case waitingForFolder(name: String)
    /// The fixed note, `ShowLinkWording.malformed`. It never repeats the link's text.
    case malformedNote
    /// The Show isn't listed: `ShowLinkWording.notFound`, with the step that might find it.
    case notFound(name: String, next: ShowLinkNextStep)
    /// Open this Show's Take list. The name is the listed one, as listed.
    case open(show: String)
    /// Something is playing or open: leave it, and offer the Show in a banner (decision 1).
    case offer(show: String)
}

/// What a "not found" note offers, by what the chosen folder holds.
public enum ShowLinkNextStep: Equatable, Sendable {
    /// The folder holds both ShowRecorder Copies: another folder might have the Show.
    case changeFolder
    /// The folder holds one Copy: the other Copy's folder might have it.
    case chooseOtherCopy
    /// The folder has no ShowRecorder Shows at all: say where ShowRecorder keeps them, with Change folder.
    case chooseShowRecorderFolder
}

extension ShowLink {
    /// The design's outcome table (section 1, with decisions 1 and 7, and Eric's 2026-12-20 review), from plain inputs.
    ///
    /// - `incomingOn`: `ShowRecorderLinkAvailability.incomingOnInThisBuild`.
    /// - `listed`: the Show names the library listed after reading the folder again. Matched with `resolve` only. When
    ///   one Show or one Take was picked, it is that one Show, which opens like any other so its Takes are read again.
    /// - `missingCopy`: the folder holds one ShowRecorder Copy and lacks the other.
    /// - `otherCopyChosen`: the second folder, for the Copy the first lacks (#46), is chosen and was read, so both
    ///   Copies were looked in. A Show in neither is then a Change folder case, not a missing Copy's.
    /// - `isBusy`: something is loaded or starting in the player, a start or Restore is running, a sheet or picker is
    ///   open, or the player screen is showing.
    public static func outcome(for request: ShowLinkRequest, incomingOn: Bool, hasFolder: Bool, listed: [String],
                               missingCopy: Bool, otherCopyChosen: Bool, isBusy: Bool) -> ShowLinkOutcome {
        guard incomingOn else { return .nothing }
        let name: String
        switch request {
        case .foreground: return .nothing
        case .malformed: return hasFolder ? .malformedNote : .nothing
        case .show(let asked): name = asked
        }
        guard hasFolder else { return .waitingForFolder(name: name) }
        if let found = resolve(name: name, in: listed) {
            return isBusy ? .offer(show: found) : .open(show: found)
        }
        let next: ShowLinkNextStep = listed.isEmpty ? .chooseShowRecorderFolder
            : missingCopy && !otherCopyChosen ? .chooseOtherCopy : .changeFolder
        return .notFound(name: name, next: next)
    }
}

/// The words for a Show link, here so a test reads each one.
public enum ShowLinkWording {
    public static let malformed = "That link from ShowRecorder couldn't be read."

    /// A Show's name as a note or banner shows it: with no format character (Unicode category Cf, such as U+202E or
    /// U+200B), control character or line or paragraph separator, so it can't hide text or turn it around, and cut to
    /// `maxShownCharacters` with an ellipsis. A joined emoji loses its U+200D and shows as its parts. Only for showing:
    /// matching uses the name as it is.
    public static func displayName(_ name: String) -> String {
        var scalars = String.UnicodeScalarView()
        scalars.append(contentsOf: name.unicodeScalars.filter {
            switch $0.properties.generalCategory {
            case .format, .control, .lineSeparator, .paragraphSeparator: false
            default: true
            }
        })
        let clean = String(scalars)
        guard clean.count > maxShownCharacters else { return clean }
        return String(clean.prefix(maxShownCharacters - 1)) + "\u{2026}"
    }

    /// The most characters of a name a note or banner shows, the ellipsis included: the date and about 50 more.
    public static let maxShownCharacters = 60

    /// `folder` is the chosen folder's name; nil says "this folder".
    public static func notFound(name: String, folder: String?) -> String {
        "Couldn't find \"\(displayName(name))\" in \(folder.map(displayName) ?? "this folder")."
    }

    /// The "not found" line in fewer words, for the player's banner when the full line doesn't fit whole: in a
    /// landscape iPhone SE's narrow column the full line needs 4 lines and there is room for 3 (Simulator, #206). It
    /// keeps the Show and the folder; the full line stays the VoiceOver label.
    public static func notFoundShort(name: String, folder: String?) -> String {
        "No \"\(displayName(name))\" in \(folder.map(displayName) ?? "this folder")."
    }

    /// The banner's line while something plays or is open.
    public static func sent(name: String) -> String {
        "ShowRecorder sent \"\(displayName(name))\"."
    }

    /// The smaller line under a Show's name on the banner.
    public static let fromShowRecorder = "From ShowRecorder"

    /// The text for a Show sent, in the order the banner tries them: the name with "From ShowRecorder" under it, then the
    /// name alone when there is no room. The source line is never cut: it is there whole or not at all. Each is a list of
    /// lines, the name first.
    public static func offerCandidates(name: String) -> [[String]] {
        let shown = displayName(name)
        return [[shown, fromShowRecorder], [shown]]
    }

    /// The action on a link that came before any folder was chosen: it opens the folder picker.
    public static let chooseFolder = "Choose folder"

    /// A link that came before any folder was chosen.
    public static func waitingForFolder(name: String) -> String {
        "To open \"\(displayName(name))\", choose the folder it's in."
    }

    /// The button for a "not found" note's next step. `missingDrive` says which Copy the folder lacks. `short` is for
    /// the player's banner in a landscape iPhone's narrow column, where the full "Also use ShowRecorder's ... folder"
    /// took three lines and left the note's own line too little room: there it is one line, and the full wording stays
    /// its VoiceOver label.
    public static func nextStep(_ step: ShowLinkNextStep, missingDrive: Bool, short: Bool = false) -> String {
        let copy = missingDrive ? "Drive" : "Device"
        switch step {
        case .changeFolder, .chooseShowRecorderFolder: return "Change folder"
        case .chooseOtherCopy: return short ? "Add \(copy) folder" : "Also use ShowRecorder's \(copy) folder"
        }
    }

    /// The banner's action.
    public static let showItsTakes = "Show its Takes"

    /// The button when ShowRecorder is installed.
    public static let openShowRecorder = "Open ShowRecorder"

    /// The button when it isn't (iOS only).
    public static let getShowRecorder = "Get ShowRecorder"

    /// Under the button while SoundcheckPlayer plays, when it is off: ShowRecorder in front could interrupt the
    /// soundcheck's audio (decision 2). Says what to do rather than only that it is off (Eric's review, 2026-12-20).
    public static let pauseToOpen = "Pause to open ShowRecorder"

    /// Under the button when ShowRecorder's App Store page couldn't load. There is no web fallback (ob2, 2026-12-20).
    public static let storeFailed = "Couldn't open the App Store. Check your internet connection and try again."

    /// A Show's Take list opened from a link, for a Show that has left the folder since.
    public static let gone = "That Show isn't in this folder now."

    /// Where ShowRecorder keeps its Shows, for the welcome screen and the link's hint. On a Mac only its Drive folder:
    /// its Device copy is in its container there, which Finder doesn't show.
    public static func showRecorderHint(onMac: Bool, onPad: Bool) -> String {
        guard !onMac else { return "Recording with ShowRecorder? Choose its Drive folder to play its Shows too." }
        let place = onPad ? "On My iPad" : "On My iPhone"
        return "Recording with ShowRecorder? Choose \(place) › ShowRecorder, or its Drive folder, to play its Shows too."
    }
}
