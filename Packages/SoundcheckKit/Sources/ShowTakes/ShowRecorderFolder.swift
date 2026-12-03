import Destinations
import Foundation
import Shows

/// ShowRecorder's Shows in the folder the operator chose (#3, #5), with each Copy found where ShowRecorder writes it. The
/// Device keeps its Shows in a "Shows" folder (On My iPhone › ShowRecorder › Shows); a Drive folder holds Show folders
/// directly. A folder holding both gives both Copies, so a Take whose Device copy has Gaps plays from the Drive.
public struct ShowRecorderFolder: Equatable, Sendable {
    /// The folder of the Device's Show folders, or nil when the folder has none.
    public var device: URL?
    /// The folder of the Drive's Show folders, or nil when the folder has none.
    public var drive: URL?

    public init(device: URL?, drive: URL?) {
        self.device = device
        self.drive = drive
    }

    /// The Copies in `folder`: its "Shows" folder is the Device's, and Show folders right in it are the Drive's. The
    /// Device's "Shows" folder itself, chosen directly, is the Device copy (#46).
    public init(picked folder: URL) {
        if Self.isDeviceShows(folder) {
            device = folder
            drive = nil
            return
        }
        let shows = folder.appending(path: "Shows", directoryHint: .isDirectory)
        device = Self.isFolder(shows) ? shows : nil
        let holdsShows = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
            .contains { $0.lastPathComponent != "Shows" && ShowList.isShowFolder($0) }
        drive = holdsShows ? folder : nil
    }

    /// The Copies in `folder`, with the one it lacks read from `other`, the optional second folder (#46). On an iPhone,
    /// On My iPhone › ShowRecorder and the Drive are separate places, so each Copy needs its own folder.
    public init(picked folder: URL, other: URL?) {
        self.init(picked: folder)
        guard let other else { return }
        switch missingCopy {
        case .drive: drive = other
        // The Device copy is in its "Shows" folder, whether the operator chose that or ShowRecorder's folder holding it.
        case .device: device = ShowRecorderFolder(picked: other).device ?? other
        case nil: break
        }
    }

    /// The Copy a second folder would add: the one this folder lacks. Nil when it holds both, or no ShowRecorder Copy
    /// at all, such as a folder of Stems from a DAW.
    public var missingCopy: DestinationKind? {
        switch (device, drive) {
        case (.some, nil): .drive
        case (nil, .some): .device
        default: nil
        }
    }

    /// The Shows, read from both Copies.
    public func shows() -> [ShowSummary] {
        guard device != nil || drive != nil else { return [] }
        return ShowList.read(device: device ?? Self.nowhere, drive: drive)
    }

    /// The Takes of the Show named `name`, each from the Copy best to play (ShowKit's rule: one without Gaps first).
    public func takes(ofShow name: String) -> [ShowTake] {
        let deviceShow = (device ?? Self.nowhere).appending(path: name, directoryHint: .isDirectory)
        let driveShow = drive?.appending(path: name, directoryHint: .isDirectory)
        // The Takes each Copy holds whole: a Device Take kept only as stand-ins (Drive only) isn't a Copy.
        let onDevice = Set(ShowList.takeMetadata(in: deviceShow).filter { $0.take.standIns == nil }.map(\.take.take))
        let onDrive = Set(driveShow.map { ShowList.takeMetadata(in: $0).map(\.take.take) } ?? [])
        return ShowList.takes(deviceShow: deviceShow, driveShow: driveShow).map { take in
            let other = take.copy == .device ? onDrive : onDevice
            return ShowTake(contents: take, otherCopyHere: other.contains(take.metadata.take))
        }
    }

    /// Stands for a missing Device copy: ShowKit's reads always take a Device folder, and find nothing here.
    static let nowhere = URL(filePath: "/var/empty/SoundcheckPlayer-no-Device-copy", directoryHint: .isDirectory)

    /// ShowRecorder's own "Shows" folder, in its Documents (On My iPhone › ShowRecorder › Shows).
    private static func isDeviceShows(_ folder: URL) -> Bool {
        folder.lastPathComponent == "Shows" && folder.deletingLastPathComponent().lastPathComponent == "Documents"
    }

    private static func isFolder(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }
}
