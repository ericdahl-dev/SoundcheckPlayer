import Destinations
import Foundation
import Observation
import Shows

/// The Shows folder the operator chose in Files (#3, Eric 2026-12-02): On My iPhone > ShowRecorder for the Shows
/// ShowRecorder keeps on the Device, or the Drive folder. Remembered with a security-scoped bookmark, the same way
/// ShowRecorder remembers its Drive folder.
@MainActor
@Observable
final class ShowsLibrary {
    private(set) var shows: [ShowSummary] = []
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
            problem = "That folder couldn't be used: \(error)"
            return
        }
        Task { await reload() }
    }

    func reload() async {
        isLoading = true
        defer { isLoading = false }
        let store = store
        let found: (shows: [ShowSummary], name: String?) = await Task.detached {
            guard let access = store.beginAccess() else { return ([], nil) }
            defer { access.end() }
            return (ShowList.read(device: Self.showsFolder(in: access.folder), drive: nil), access.folder.lastPathComponent)
        }.value
        shows = found.shows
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

    /// ShowRecorder keeps Device Shows in its Documents' "Shows" folder; a Drive folder holds Show folders directly.
    nonisolated static func showsFolder(in folder: URL) -> URL {
        let shows = folder.appending(path: "Shows", directoryHint: .isDirectory)
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: shows.path, isDirectory: &isDirectory) && isDirectory.boolValue ? shows : folder
    }
}
