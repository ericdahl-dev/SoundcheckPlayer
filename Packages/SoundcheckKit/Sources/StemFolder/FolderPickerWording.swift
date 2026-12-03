/// The line under "Choose folder" on the first screen, on how to use the system's folder picker. A tester thought he
/// could "only select one" file: the picker shows a folder's files grayed out, and nothing said to open the folder
/// and confirm.
public enum FolderPickerWording {
    /// On an iPhone or iPad the picker's button reads "Open" (a tester's report, 2026-12-03). On a Mac the app sets no
    /// label for the panel's button, so the line names none.
    public static func hint(onMac: Bool) -> String {
        onMac
            ? "Select the folder itself. You don't pick the files in it."
            : "Open the folder, then tap Open. You don't pick the files."
    }
}
