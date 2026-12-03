/// The line under "Choose folder" on the first screen, on how to use the system's folder picker. A tester thought he
/// could "only select one" file: the picker shows a folder's files grayed out, and nothing said which folder to stop
/// at and confirm.
///
/// It names the level that loads (#143). The folder holding ShowRecorder's Show folders does: ShowRecorder's own
/// folder, its "Shows" folder, or a Drive folder. One Show's folder or one Take's folder loads nothing, and a Take's
/// folder is where the picker shows only grayed-out files. A folder of Stems loads chosen itself, or from the folder
/// right above it.
public enum FolderPickerWording {
    /// On an iPhone or iPad the picker's button reads "Open" (a tester's report, 2026-12-03). On a Mac the app sets no
    /// label for the panel's button, so the line names none.
    public static func hint(onMac: Bool) -> String {
        onMac
            ? "Select the folder that holds your Shows, not one Show or Take, or your folder of Stems. "
                + "You don't pick the files in it."
            : "Go to the folder that holds your Shows, not into one Show or Take, or to your folder of Stems. "
                + "Then tap Open. You don't pick the files."
    }
}
