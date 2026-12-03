/// One chip in the player screen's status strip (#67): quiet when fine, filled when something needs doing.
public struct PlayerChip: Equatable, Sendable, Identifiable {
    public enum Kind: Equatable, Sendable {
        /// The Mixer's name, or "No mixer": opens the Mixer sheet.
        case mixer
        /// No Mixer on an interface past 2 outputs (#65): opens the Mixer sheet's hand-set list.
        case handSet
        /// What a switch put on USB: opens the Mixer sheet.
        case routing
        /// The Stems: opens the channels.
        case stems
        /// Stems past the outputs: opens the channels.
        case wontPlay
        /// The preview plays: a tap turns it off.
        case previewOn
        /// The preview is offered but off: a tap turns it on.
        case previewOff
    }

    public enum Tone: Equatable, Sendable { case quiet, warning, info }

    public var kind: Kind
    public var tone: Tone
    public var text: String
    public var id: Kind { kind }
}

/// Which chips show for each state (#67).
public enum PlayerChips {
    /// The preview: its chip first, then the Mixer. A problem: the filled chips first, then the Mixer unless the
    /// hand-set chip stands in for it. Otherwise: the Mixer, what the Mixer confirmed on USB when there's a Mixer, and
    /// the Stems.
    public static func chips(for state: PlayerState) -> [PlayerChip] {
        let mixer = PlayerChip(kind: .mixer, tone: .quiet, text: state.mixer ?? "No mixer")
        if state.previewMixing {
            return [PlayerChip(kind: .previewOn, tone: .info, text: "Preview on"), mixer]
        }
        var problems: [PlayerChip] = []
        let handSet = offersHandSet(outputs: state.outputs, previewMixing: false, mixerSetUp: state.mixer != nil)
        if handSet { problems.append(PlayerChip(kind: .handSet, tone: .warning, text: "Set USB by hand")) }
        if state.unplayableChannels > 0 {
            problems.append(PlayerChip(kind: .wontPlay, tone: .warning, text: "\(state.unplayableChannels) won't play"))
        }
        if state.previewOffered { problems.append(PlayerChip(kind: .previewOff, tone: .quiet, text: "Preview off")) }
        if !problems.isEmpty {
            return Array((handSet ? problems : problems + [mixer]).prefix(3))
        }
        var chips = [mixer]
        if state.mixer != nil {
            // Only what the Mixer read back is "on USB" (#124); a switch it didn't confirm fills the chip.
            let text = state.switched.map { "\($0) on USB" } ?? (state.switchUnconfirmed ? "Not confirmed" : "Not switched")
            chips.append(PlayerChip(kind: .routing, tone: state.switchUnconfirmed ? .warning : .quiet, text: text))
        }
        chips.append(PlayerChip(kind: .stems, tone: .quiet, text: state.stemCount == 1 ? "1 Stem" : "\(state.stemCount) Stems"))
        return chips
    }

    /// The hand-set chip (#65): no Mixer, and an interface past 2 outputs, with the preview off. A phone's own speaker
    /// or headphones have nothing to set by hand.
    public static func offersHandSet(outputs: Int?, previewMixing: Bool, mixerSetUp: Bool) -> Bool {
        guard let outputs else { return false }
        return outputs > 2 && !previewMixing && !mixerSetUp
    }
}
