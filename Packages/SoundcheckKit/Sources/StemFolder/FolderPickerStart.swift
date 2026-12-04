import Foundation

/// Where the system's folder picker starts once a folder is remembered (#143, question 2), so choosing another Show
/// or another export doesn't begin from wherever the system last was. The app passes the answer to SwiftUI's
/// `fileDialogDefaultDirectory`. It is a hint: a picker that ignores it starts where it always did.
///
/// On an iPhone or iPad it is the remembered folder itself, the one folder the app was given. Apple's page for the
/// picker's starting folder doesn't say which folders it accepts; developers report that it ignores one the app
/// wasn't given, and the app is given nothing above the pick. A sibling is then one step back in the picker.
///
/// On a Mac it is the folder above, where the remembered folder and its siblings are listed and one is selected. The
/// Mac's open panel is the system's own and goes to any folder by its path, so the app needs no access there. Only
/// the path is worked out here: nothing above the remembered folder is ever read.
public enum FolderPickerStart {
    public enum Picker: Sendable {
        /// The first screen's "Choose folder", and the toolbar's "Change folder".
        case folder
        /// The second folder, for the ShowRecorder Copy the first lacks (#46).
        case otherCopy
    }

    /// `folder` and `otherCopy` are the remembered folders, nil when none is remembered or it can't be found now. The
    /// second folder's picker starts from its own folder, else from the first's; the first never starts from the
    /// second's. Nil leaves the picker to the system.
    public static func url(for picker: Picker, folder: URL?, otherCopy: URL?, onMac: Bool) -> URL? {
        let remembered: URL? =
            switch picker {
            case .folder: folder
            case .otherCopy: otherCopy ?? folder
            }
        guard let remembered, remembered.isFileURL else { return nil }
        // A volume's top folder has nothing above it.
        guard onMac, remembered.pathComponents.count > 1 else { return remembered }
        return remembered.deletingLastPathComponent()
    }
}
