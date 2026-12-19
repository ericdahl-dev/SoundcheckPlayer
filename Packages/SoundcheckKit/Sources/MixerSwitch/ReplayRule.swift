/// What one play of the loaded Take or folder of Stems settled on (UX-03, UX-04): the Mixer's address then, whether a
/// switch was pending once it started, and whether the operator chose "Play without switching".
public struct SettledPlay: Equatable, Sendable {
    public var host: String?
    public var switched: Bool
    public var declined: Bool

    public init(host: String?, switched: Bool, declined: Bool = false) {
        self.host = host
        self.switched = switched
        self.declined = declined
    }
}

/// Whether Play on the loaded, paused item resumes or goes through the start flow again (UX-03, UX-04). Pure, so it
/// runs and is tested anywhere, with no Mixer.
public enum ReplayRule {
    /// True when the start flow runs again (read, ask, switch); false when Play resumes at once.
    /// - Parameters:
    ///   - settled: what this play settled on; nil when nothing has, for a new play.
    ///   - host: the Mixer's address now; nil with no Mixer set up.
    ///   - pending: whether a switch waits for its Restore now, on any Mixer.
    public static func startsAgain(settled: SettledPlay?, host: String?, pending: Bool) -> Bool {
        // Nothing to offer with no Mixer, and never a second question while a switch waits for its Restore.
        guard host != nil, !pending else { return false }
        // A new play goes through the start flow, as it always has.
        guard let settled else { return true }
        // "Play without switching" holds for the rest of that play.
        if settled.declined { return false }
        // A Mixer set up, or a different one, since the play began (#167); or its switch put back since (#166).
        return settled.host != host || settled.switched
    }
}
