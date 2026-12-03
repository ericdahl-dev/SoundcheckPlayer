import AVFAudio
import Destinations
import Foundation
import Observation
import Shows
import StemFolder

/// The folder the operator chose in Files (#3, #23): a DAW's folder of Stems, a folder of such folders, or
/// ShowRecorder's (On My iPhone > ShowRecorder, or its Drive folder), or one holding both. ShowRecorder's Shows are
/// read by ShowKit's ShowList, everything else that holds audio by StemFolderScan. Remembered with a security-scoped
/// bookmark, the same way ShowRecorder remembers its Drive folder.
@MainActor
@Observable
final class ShowsLibrary {
    private(set) var shows: [ShowSummary] = []
    /// Folders of Stems that aren't ShowRecorder's: DAW exports (#23).
    private(set) var stemFolders: [StemFolderSummary] = []
    private(set) var folderName: String?
    private(set) var problem: String?
    private(set) var isLoading = false

    @ObservationIgnored let store = DriveFolderStore(storage: UserDefaultsBookmarkStorage(key: "showsFolder"))

    var hasFolder: Bool { folderName != nil }

    func choose(_ url: URL) {
        do {
            try store.choose(url)
            problem = nil
        } catch {
            problem = "That folder couldn't be opened. Choose it again, or choose another folder."
            return
        }
        Task { await reload() }
    }

    func reload() async {
        isLoading = true
        defer { isLoading = false }
        let store = store
        let found: (shows: [ShowSummary], folders: [StemFolderSummary], name: String?) = await Task.detached {
            guard let access = store.beginAccess() else { return ([], [], nil) }
            defer { access.end() }
            return (ShowList.read(device: Self.showsFolder(in: access.folder), drive: nil),
                    StemFolderScan.stemFolders(in: access.folder), access.folder.lastPathComponent)
        }.value
        shows = found.shows
        stemFolders = found.folders
        folderName = found.name
    }

    /// The Takes of `show`, each opened to play, with the folder held open for as long as it plays.
    func takes(of show: ShowSummary) async -> (takes: [TakeContents], access: DriveAccess?) {
        let store = store
        return await Task.detached {
            guard let access = store.beginAccess() else { return ([], nil) }
            let folder = Self.showsFolder(in: access.folder).appending(path: show.name, directoryHint: .isDirectory)
            return (ShowList.takes(deviceShow: folder, driveShow: nil), access)
        }.value
    }

    /// The picked folder, held open, for playing a folder of Stems in it.
    func openFolder() async -> DriveAccess? {
        let store = store
        return await Task.detached { store.beginAccess() }.value
    }

    /// The automatic channels for `folder`'s files (#23), reading each file's channel count. A file that can't be
    /// opened counts as mono; playing it then says what's wrong.
    func assignments(for folder: StemFolderSummary) async -> [ChannelAssignment] {
        let store = store
        return await Task.detached {
            let access = store.beginAccess()
            defer { access?.end() }
            let infos = folder.files.map { url in
                StemFileInfo(name: url.lastPathComponent,
                             channelCount: (try? AVAudioFile(forReading: url)).map { Int($0.fileFormat.channelCount) } ?? 1)
            }
            return ChannelRules.automatic(infos)
        }.value
    }

    /// ShowRecorder keeps Device Shows in its Documents' "Shows" folder; a Drive folder holds Show folders directly.
    nonisolated static func showsFolder(in folder: URL) -> URL {
        let shows = folder.appending(path: "Shows", directoryHint: .isDirectory)
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: shows.path, isDirectory: &isDirectory) && isDirectory.boolValue ? shows : folder
    }
}
