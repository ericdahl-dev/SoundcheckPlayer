import Destinations
import Foundation
import Shows
import TakeFile

/// One Show's folder or one Take's folder, picked itself (#143): one or two folders deeper than the folder that holds
/// the Shows. The app is given only that folder, so nothing is read from the folder above it. Which Copy it is comes
/// from where it is: under ShowRecorder's own "Shows" folder it is the Device copy, anywhere else the Drive copy.
public enum PickedAlone: Equatable, Sendable {
    case show(URL, copy: DestinationKind)
    case take(URL, copy: DestinationKind)
}

/// ShowRecorder's Shows in the folder the operator chose (#3, #5), with each Copy found where ShowRecorder writes it. The
/// Device keeps its Shows in a "Shows" folder (On My iPhone › ShowRecorder › Shows); a Drive folder holds Show folders
/// directly. A folder holding both gives both Copies, so a Take whose Device copy has Gaps plays from the Drive. One
/// Show's folder, or one Take's, opens as that Show or that Take (#143).
public struct ShowRecorderFolder: Equatable, Sendable {
    /// The folder of the Device's Show folders, or nil when the folder has none.
    public var device: URL?
    /// The folder of the Drive's Show folders, or nil when the folder has none.
    public var drive: URL?
    /// The Show or Take the operator picked itself, when the folder holds no Shows. It has no second folder (#46): the
    /// other Copy of one Show or Take can't be matched from a folder of Shows by this rule yet.
    public var alone: PickedAlone?

    public init(device: URL?, drive: URL?) {
        self.device = device
        self.drive = drive
    }

    /// The Copies in `folder`: its "Shows" folder is the Device's, and Show folders right in it are the Drive's. The
    /// Device's "Shows" folder itself, chosen directly, is the Device copy (#46). A folder with neither is looked at as
    /// one Take (it has a `Take.json`), then as one Show (#143).
    public init(picked folder: URL) {
        if Self.isDeviceShows(folder) {
            self.init(device: folder, drive: nil)
            return
        }
        let shows = folder.appending(path: "Shows", directoryHint: .isDirectory)
        let holdsShows = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
            .contains { $0.lastPathComponent != "Shows" && ShowList.isShowFolder($0) }
        self.init(device: Self.isFolder(shows) ? shows : nil, drive: holdsShows ? folder : nil)
        if device == nil, drive == nil { alone = Self.showOrTake(folder) }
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

    /// The Shows, read from both Copies. A Show or Take picked itself gives its one Show, or none when it can't play.
    public func shows() -> [ShowSummary] {
        if let alone { return Self.summary(of: alone).map { [$0] } ?? [] }
        guard device != nil || drive != nil else { return [] }
        return ShowList.read(device: device ?? Self.nowhere, drive: drive)
    }

    /// The Takes of the Show named `name`, each from the Copy best to play (ShowKit's rule: one without Gaps first).
    public func takes(ofShow name: String) -> [ShowTake] {
        if let alone { return Self.summary(of: alone)?.name == name ? Self.takes(of: alone) : [] }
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

    /// The Takes to list at once when the operator picked one Show or one Take (#143): a Show's Takes, or the one Take.
    /// Empty when it has none that play. Nil for a folder of Shows, which lists its Shows first.
    public func aloneTakes() -> [ShowTake]? {
        alone.map(Self.takes(of:))
    }

    /// What the list says when the folder gives nothing to play, or nil when it does. `name` is the folder's name, and
    /// `hasStems` whether a folder of Stems was found in it.
    public func emptyNote(named name: String, hasStems: Bool) -> String? {
        guard !hasStems else { return nil }
        switch alone {
        case .show:
            return aloneTakes()?.isEmpty == true ? "No Takes in \(name)." : nil
        case .take(let folder, let copy):
            guard let metadata = try? TakeMetadata.read(fromTakeFolder: folder) else {
                return "\(name) is a ShowRecorder Take, but its Take.json can't be read."
            }
            guard copy == .device, metadata.standIns != nil else { return nil }
            return "\(name) was recorded Drive only, so its Stems are on the Drive. Choose the Take there."
        case nil:
            return shows().isEmpty ? "No Stems or Shows in \(name). Choose your folder of Stems, or ShowRecorder's folder." : nil
        }
    }

    /// Stands for a missing Device copy: ShowKit's reads always take a Device folder, and find nothing here.
    static let nowhere = URL(filePath: "/var/empty/SoundcheckPlayer-no-Device-copy", directoryHint: .isDirectory)

    /// ShowRecorder's own "Shows" folder, in its Documents (On My iPhone › ShowRecorder › Shows).
    private static func isDeviceShows(_ folder: URL) -> Bool {
        folder.lastPathComponent == "Shows" && folder.deletingLastPathComponent().lastPathComponent == "Documents"
    }

    /// `folder` as one Take or one Show, or nil when it is neither. A Take has a `Take.json`, readable or not. A Show
    /// has a `Show.json` or a Take folder: ShowKit's rule alone would also take a DAW's folder of "Take 1", "Take 2".
    private static func showOrTake(_ folder: URL) -> PickedAlone? {
        let fm = FileManager.default
        let above = folder.deletingLastPathComponent()
        if fm.fileExists(atPath: folder.appending(path: TakeMetadata.fileName).path) {
            return .take(folder, copy: isDeviceShows(above.deletingLastPathComponent()) ? .device : .drive)
        }
        guard ShowList.isShowFolder(folder),
              fm.fileExists(atPath: folder.appending(path: ShowFile.fileName).path) || !ShowList.takeMetadata(in: folder).isEmpty
        else { return nil }
        return .show(folder, copy: isDeviceShows(above) ? .device : .drive)
    }

    /// The Takes of a Show or Take picked itself, read from that folder only. A Device Take that holds only stand-ins
    /// (Drive only) isn't a whole Copy, as in ShowKit's rule, so it gives none.
    private static func takes(of alone: PickedAlone) -> [ShowTake] {
        switch alone {
        case .show(let folder, let copy):
            return ShowList.takes(deviceShow: copy == .device ? folder : nowhere, driveShow: copy == .drive ? folder : nil)
                .map { ShowTake(contents: $0, otherCopyHere: false) }
        case .take(let folder, let copy):
            guard let metadata = try? TakeMetadata.read(fromTakeFolder: folder), !(copy == .device && metadata.standIns != nil)
            else { return [] }
            let contents = TakeContents(metadata: metadata, folder: folder, copy: copy, outcome: metadata.outcome(ofCopy: copy))
            return [ShowTake(contents: contents, otherCopyHere: false)]
        }
    }

    /// The Show of a Show or Take picked itself, in the Show list's terms. A Show is named after its folder, as in the
    /// Show list. A Take's Show is named from its `Take.json`, since the Show's folder can't be read; with no Take that
    /// plays there is no Show to list.
    private static func summary(of alone: PickedAlone) -> ShowSummary? {
        let takes = takes(of: alone).map(\.contents)
        let name: String, showFolder: URL, copy: DestinationKind
        switch alone {
        case .show(let folder, let kind):
            (name, showFolder, copy) = (folder.lastPathComponent, folder, kind)
        case .take(let folder, let kind):
            guard let take = takes.first else { return nil }
            (name, showFolder, copy) = (take.metadata.show, folder.deletingLastPathComponent(), kind)
        }
        let spans = takes.map { take in
            let seconds = Double(TakeTransport.open(take).lengthFrames) / Double(max(take.sampleRate, 1))
            return (start: take.metadata.startedAt, end: take.metadata.startedAt.addingTimeInterval(seconds))
        }
        let file = alone == .show(showFolder, copy: copy) ? ShowFile.read(from: showFolder) : nil
        let first = spans.map(\.start).min()
        let start = file?.startedAt ?? first ?? .distantPast
        let order: [CopyOutcome] = [.complete, .repaired, .hasGaps, .repairFailed]
        let outcome = takes.map(\.outcome).max { (order.firstIndex(of: $0) ?? 0) < (order.firstIndex(of: $1) ?? 0) } ?? .complete
        return ShowSummary(
            name: name, folder: showFolder, startedAt: start, takeCount: takes.count,
            duration: spans.map(\.end).max().map { $0.timeIntervalSince(first ?? start) } ?? 0,
            deviceCopy: copy == .device ? outcome : nil, driveCopy: copy == .drive ? outcome : nil,
            driveCopyWritten: file?.driveCopyWritten, driveConnected: copy == .drive)
    }

    private static func isFolder(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }
}
