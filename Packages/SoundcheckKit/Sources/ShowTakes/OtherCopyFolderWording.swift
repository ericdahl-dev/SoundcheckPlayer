import Destinations

/// The line under the second folder's button (#46): what the other Copy is for and, on an iPhone or iPad, where
/// ShowRecorder's Device copy is in Files.
public enum OtherCopyFolderWording {
    /// `missing` is the Copy the second folder would add. On a Mac the line names no place: ShowRecorder's Device copy
    /// is in its container there, which Finder doesn't show.
    public static func footer(missing: DestinationKind, onMac: Bool, onPad: Bool) -> String {
        switch missing {
        case .drive:
            return "A Take whose Device copy has Gaps then plays from the Drive copy."
        case .device:
            let plays = "A Take whose Drive copy has Gaps then plays from the Device copy."
            guard !onMac else { return plays }
            let place = onPad ? "On My iPad" : "On My iPhone"
            return "Choose \(place) › ShowRecorder, or one Show or one Take in it. " + plays
        }
    }
}
