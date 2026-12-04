import Foundation

/// A folder of Stems that isn't ShowRecorder's (#23): a DAW export, say. Its audio files, in natural name order.
public struct StemFolderSummary: Equatable, Sendable, Identifiable {
    public var id: URL { folder }
    public var name: String
    public var folder: URL
    public var files: [URL]

    public init(name: String, folder: URL, files: [URL]) {
        self.name = name
        self.folder = folder
        self.files = files
    }
}

/// Finds folders of Stems in the folder the operator picked (#23), leaving ShowRecorder's Shows to `ShowList`.
public enum StemFolderScan {
    /// File extensions played as Stems: whatever Apple's reader opens (slice 2 tests each).
    public static let audioExtensions: Set<String> = ["wav", "wave", "bwf", "aif", "aiff", "aifc", "caf", "m4a", "flac", "mp3", "aac"]

    public static func isAudio(_ url: URL) -> Bool {
        let name = url.lastPathComponent
        return !name.hasPrefix(".") && audioExtensions.contains(url.pathExtension.lowercased())
    }

    /// The audio files directly in `folder`, in natural name order, hidden files left out.
    public static func audioFiles(in folder: URL) -> [URL] {
        contents(of: folder).filter { !isDirectory($0) && isAudio($0) }
            .sorted { ChannelRules.naturalOrder($0.lastPathComponent, $1.lastPathComponent) }
    }

    /// The picked folder itself when it holds audio files, then each folder directly in it that does, in natural
    /// order. ShowRecorder material is left out: a Take folder (it has a `Take.json`), a Show (its folders do), and
    /// a folder called "Shows" (ShowRecorder's own). A picked folder that is itself a Take is ShowRecorder's all the
    /// way down (#143), so no folder in it lists, such as a Drive only Take's stand-ins.
    public static func stemFolders(in root: URL) -> [StemFolderSummary] {
        guard !hasTakeFile(root) else { return [] }
        let subfolders = contents(of: root).filter(isDirectory)
            .sorted { ChannelRules.naturalOrder($0.lastPathComponent, $1.lastPathComponent) }
        return ([root] + subfolders).compactMap { folder in
            guard !isShowRecorderMaterial(folder) else { return nil }
            let files = audioFiles(in: folder)
            return files.isEmpty ? nil : StemFolderSummary(name: folder.lastPathComponent, folder: folder, files: files)
        }
    }

    /// A Take folder, a Show (a folder of Take folders) or ShowRecorder's "Shows" folder.
    static func isShowRecorderMaterial(_ folder: URL) -> Bool {
        if folder.lastPathComponent == "Shows" || hasTakeFile(folder) { return true }
        return contents(of: folder).contains { isDirectory($0) && hasTakeFile($0) }
    }

    private static func hasTakeFile(_ folder: URL) -> Bool {
        FileManager.default.fileExists(atPath: folder.appendingPathComponent("Take.json").path)
    }

    private static func contents(of folder: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey],
                                                      options: [.skipsHiddenFiles])) ?? []
    }

    private static func isDirectory(_ url: URL) -> Bool {
        var directory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &directory) && directory.boolValue
    }
}
