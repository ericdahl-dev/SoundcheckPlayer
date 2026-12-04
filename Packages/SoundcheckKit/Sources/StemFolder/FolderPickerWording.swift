/// The line under "Choose folder" on the first screen, on how to use the system's folder picker. A tester thought he
/// could "only select one" file: the picker shows a folder's files grayed out, and nothing said to stop at a folder
/// and confirm.
///
/// It names no level, since any level opens (#143): ShowRecorder's folder, its "Shows" folder or a Drive folder lists
/// the Shows, one Show's folder lists its Takes, one Take's folder lists that Take, and a folder of Stems (or a folder
/// of such folders) lists under Stems.
public enum FolderPickerWording {
    /// On an iPhone or iPad the picker's button reads "Open" (a tester's report, 2026-12-03) and the files look gray.
    /// On a Mac the app sets no label for the panel's button, so the line names none, and it says nothing about gray
    /// files: Apple's docs don't say how a folder-only Open panel draws them.
    public static func hint(onMac: Bool) -> String {
        onMac
            ? "Select the folder. You don't pick the files in it."
            : "Go to the folder, then tap Open. The files look gray; you don't pick them."
    }
}
