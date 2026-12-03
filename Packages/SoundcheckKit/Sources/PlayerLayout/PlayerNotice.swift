/// The line under the player screen's chips (#124): what the start flow says about this screen's switch, such as
/// "Mixer not found. Playing without switching inputs." A switch never goes wrong silently.
public enum PlayerNotice {
    /// Shown while this screen's Take or folder is the one loaded, playing or paused, in every layout.
    public static func line(_ state: PlayerState) -> String? {
        state.isLoaded ? state.notice : nil
    }
}
