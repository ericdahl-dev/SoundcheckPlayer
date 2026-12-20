/// What the app does with a Show link, once it has read its folder again. None of these plays, switches the Mixer,
/// changes a setting or writes anything: a link only ever shows something.
public enum ShowLinkOutcome: Equatable, Sendable {
    /// Nothing beyond coming to the front: the link is off in this build, asks for no Show, or its Show is already the
    /// first screen.
    case nothing
    /// No folder chosen yet. The welcome screen already says where ShowRecorder keeps its Shows, so nothing is added.
    case noFolder
    /// The fixed note, `ShowLinkWording.malformed`. It never repeats the link's text.
    case malformedNote
    /// The folder has no ShowRecorder Shows, or lacks one Copy: the "Choose its Drive folder" hint, with Change folder.
    case showRecorderHint
    /// The folder holds both Copies and not this Show: `ShowLinkWording.notFound`.
    case notFound(name: String)
    /// Open this Show's Take list. The name is the listed one, as listed.
    case open(show: String)
    /// Something is playing or open: leave it, and offer the Show in a banner (decision 1).
    case offer(show: String)
}

extension ShowLink {
    /// The design's outcome table (section 1, with decisions 1 and 7), from plain inputs.
    ///
    /// - `incomingOn`: `ShowRecorderLinkAvailability.incomingOnInThisBuild`.
    /// - `listed`: the Show names the library listed after reading the folder again. Matched with `resolve` only.
    /// - `aloneShow`: one Show or one Take was picked, so `listed` is that Show and its Takes are the first screen.
    /// - `missingCopy`: the folder holds one ShowRecorder Copy and lacks the other.
    /// - `isBusy`: something is loaded in the player, a start or Restore is running, or a sheet or picker is open.
    public static func outcome(for request: ShowLinkRequest, incomingOn: Bool, hasFolder: Bool, listed: [String],
                               aloneShow: Bool, missingCopy: Bool, isBusy: Bool) -> ShowLinkOutcome {
        guard incomingOn else { return .nothing }
        let name: String
        switch request {
        case .foreground: return .nothing
        case .malformed: return hasFolder ? .malformedNote : .noFolder
        case .show(let asked): name = asked
        }
        guard hasFolder else { return .noFolder }
        if let found = resolve(name: name, in: listed) {
            if aloneShow { return .nothing }
            return isBusy ? .offer(show: found) : .open(show: found)
        }
        return listed.isEmpty || missingCopy ? .showRecorderHint : .notFound(name: name)
    }
}

/// The words for a Show link, here so a test reads each one.
public enum ShowLinkWording {
    public static let malformed = "That link from ShowRecorder couldn't be read."

    /// `folder` is the chosen folder's name; nil says "this folder".
    public static func notFound(name: String, folder: String?) -> String {
        "Couldn't find \"\(name)\" in \(folder ?? "this folder")."
    }

    /// The banner's line while something plays or is open.
    public static func sent(name: String) -> String {
        "ShowRecorder sent \"\(name)\"."
    }

    /// The banner's action.
    public static let showItsTakes = "Show its Takes"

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
