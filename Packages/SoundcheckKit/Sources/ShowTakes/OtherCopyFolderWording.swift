import Destinations

/// The line under the second folder's button (#46): what the other Copy is for and, on an iPhone or iPad, where
/// ShowRecorder's Device copy is in Files.
public enum OtherCopyFolderWording {
    /// `missing` is the Copy the second folder would add. On a Mac the line names no place: ShowRecorder's Device copy
    /// is in its container there, which Finder doesn't show.
    public static func footer(missing: DestinationKind, onMac: Bool, onPad: Bool) -> String {
        // "Optional" first, and Gaps said in plain words, for someone who has never seen a Gap (UX-23).
        switch missing {
        case .drive:
            return "Optional. With both folders, a Take whose Device copy has Gaps (missing audio) plays from the Drive copy instead."
        case .device:
            let plays = "With both folders, a Take whose Drive copy has Gaps (missing audio) plays from the Device copy instead."
            guard !onMac else { return "Optional. " + plays }
            let place = onPad ? "On My iPad" : "On My iPhone"
            return "Optional. Choose \(place) › ShowRecorder, or one Show or one Take in it. " + plays
        }
    }
}
