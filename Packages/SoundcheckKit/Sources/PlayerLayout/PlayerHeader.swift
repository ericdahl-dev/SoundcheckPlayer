import Playback

/// What the player screen shows about playback, for its header and chips (#67): the pure input to their rules.
public struct PlayerState: Equatable, Sendable {
    /// This screen's Take or folder is the one loaded.
    public var isLoaded: Bool
    public var isPlaying: Bool
    /// The audio interface's name, its outputs and rate, once it's open.
    public var interface: String?
    public var outputs: Int?
    public var sampleRate: Double?
    /// The stereo prep preview is offered, and whether it plays (#39).
    public var previewOffered: Bool
    public var previewMixing: Bool
    /// The Mixer set up for Mixer Link, by name or address; nil when there is none.
    public var mixer: String?
    /// The channels the Mixer read back on USB after a switch, as "1-18"; nil when none did (#124).
    public var switched: String?
    /// A switch was sent that the Mixer hasn't confirmed, in whole or in part (#124).
    public var switchUnconfirmed: Bool
    /// What the start flow says about this screen's switch (#124): the Mixer wasn't found, or didn't confirm it.
    public var notice: String?
    /// Channels with a Stem past the interface's outputs, with the preview off.
    public var unplayableChannels: Int
    public var stemCount: Int

    public init(isLoaded: Bool, isPlaying: Bool, interface: String?, outputs: Int?, sampleRate: Double?, previewOffered: Bool,
                previewMixing: Bool, mixer: String?, switched: String?, unplayableChannels: Int, stemCount: Int,
                switchUnconfirmed: Bool = false, notice: String? = nil) {
        self.isLoaded = isLoaded
        self.isPlaying = isPlaying
        self.interface = interface
        self.outputs = outputs
        self.sampleRate = sampleRate
        self.previewOffered = previewOffered
        self.previewMixing = previewMixing
        self.mixer = mixer
        self.switched = switched
        self.unplayableChannels = unplayableChannels
        self.stemCount = stemCount
        self.switchUnconfirmed = switchUnconfirmed
        self.notice = notice
    }
}

/// The header's dot and word, and its one line, as on ShowRecorder's record screen (#67).
public enum PlayerHeader {
    public enum Status: Equatable, Sendable {
        case ready, playing, paused, preview

        public var word: String {
            switch self {
            case .ready: "Ready"
            case .playing: "Playing"
            case .paused: "Paused"
            case .preview: "Preview"
            }
        }
    }

    /// Ready until this screen's item is loaded; Preview while the preview mix plays (#39).
    public static func status(_ state: PlayerState) -> Status {
        guard state.isLoaded else { return .ready }
        guard state.isPlaying else { return .paused }
        return state.previewMixing ? .preview : .playing
    }

    /// "X18/XR18 · 18 out · 48 kHz"; a phone's own output, 2 or fewer, without the count.
    public static func line(_ state: PlayerState) -> String {
        guard state.isLoaded, let interface = state.interface else { return "Press Play to open the audio interface" }
        var parts = [interface]
        if let outputs = state.outputs, outputs > 2 { parts.append("\(outputs) out") }
        if let rate = state.sampleRate { parts.append(PlaybackStatus.rate(rate)) }
        return parts.joined(separator: " · ")
    }
}
