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

    public var copy: DestinationKind {
        switch self {
        case .show(_, let copy), .take(_, let copy): copy
        }
    }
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
    /// The Show or Take the operator picked itself, when the folder holds no Shows.
    public var alone: PickedAlone?
    /// The second folder (#46), when it is one Show's folder or one Take's: the Copy the first folder lacks, whatever
    /// its place says. A second folder that holds Shows is in `device` or `drive`.
    public var otherAlone: PickedAlone?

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
    /// On My iPhone › ShowRecorder and the Drive are separate places, so each Copy needs its own folder. The second
    /// folder is read at any level the first is (#143): ShowRecorder's folder, its "Shows" folder, a Drive folder, one
    /// Show or one Take.
    public init(picked folder: URL, other: URL?) {
        self.init(picked: folder)
        guard let other, let missing = missingCopy else { return }
        let second = ShowRecorderFolder(picked: other)
        switch (second.alone, missing) {
        case (.show(let show, _), _): otherAlone = .show(show, copy: missing)
        case (.take(let take, _), _): otherAlone = .take(take, copy: missing)
        // Show folders right in it, or in its "Shows" folder; a folder with neither is taken as it is, as before.
        case (nil, .drive): drive = second.drive ?? second.device ?? other
        // The Device copy is in its "Shows" folder, whether the operator chose that or ShowRecorder's folder holding it.
        case (nil, .device): device = second.device ?? other
        }
    }

    /// The Copy a second folder would add: the one this folder lacks. Nil when it holds both, or no ShowRecorder Copy
    /// at all, such as a folder of Stems from a DAW. A picked Show or Take lacks the Copy it isn't (#143).
    public var missingCopy: DestinationKind? {
        switch (place(of: .device), place(of: .drive)) {
        case (.some, nil): .drive
        case (nil, .some): .device
        default: nil
        }
    }

    /// The Shows, read from both Copies. A Show or Take picked itself gives its one Show, or none when it can't play.
    public func shows() -> [ShowSummary] {
        if alone != nil { return aloneSummary().map { [$0] } ?? [] }
        guard device != nil || drive != nil else { return [] }
        return ShowList.read(device: device ?? Self.nowhere, drive: drive)
    }

    /// The Takes of the Show named `name`, each from the Copy best to play (ShowKit's rule: one without Gaps first).
    /// A picked Take gives that Take only, from whichever Copy is best.
    public func takes(ofShow name: String) -> [ShowTake] {
        var only: Int?
        if let alone {
            guard aloneShowName == name else { return [] }
            if case .take(let folder, _) = alone {
                guard let take = try? TakeMetadata.read(fromTakeFolder: folder) else { return [] }
                only = take.take
            }
        }
        let deviceTakes = found(.device, show: name)
        let driveTakes = found(.drive, show: name)
        // The Takes each Copy holds whole: a Device Take kept only as stand-ins (Drive only) isn't a Copy.
        let onDevice = Set(deviceTakes.filter { $0.take.standIns == nil }.map(\.take.take))
        let onDrive = Set(driveTakes.map(\.take.take))
        let contents: [TakeContents]
        if isTake(.device) || isTake(.drive) {
            // ShowKit chooses between two Show folders. One Take's folder has no Show folder the app may read.
            contents = Self.best(device: deviceTakes, drive: driveTakes)
        } else {
            contents = ShowList.takes(deviceShow: showFolder(.device, show: name) ?? Self.nowhere, driveShow: showFolder(.drive, show: name))
        }
        return contents.filter { only == nil || $0.metadata.take == only }.map { take in
            let other = take.copy == .device ? onDrive : onDevice
            return ShowTake(contents: take, otherCopyHere: other.contains(take.metadata.take))
        }
    }

    /// The Takes to list at once when the operator picked one Show or one Take (#143): a Show's Takes, or the one Take.
    /// Empty when it has none that play. Nil for a folder of Shows, which lists its Shows first.
    public func aloneTakes() -> [ShowTake]? {
        guard alone != nil else { return nil }
        return aloneShowName.map(takes(ofShow:)) ?? []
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
            // With its Drive copy in the second folder, the Take plays from there.
            guard aloneTakes()?.isEmpty == true, copy == .device, metadata.standIns != nil else { return nil }
            return "\(name) was recorded Drive only, so its Stems are on the Drive. Choose the Take there."
        case nil:
            return shows().isEmpty ? "No Stems or Shows in \(name). Choose your folder of Stems, or ShowRecorder's folder." : nil
        }
    }

    /// Where one Copy is: a folder of Show folders, one Show's folder or one Take's folder.
    private enum Place {
        case shows(URL)
        case show(URL)
        case take(URL)
    }

    private func place(of kind: DestinationKind) -> Place? {
        for case let picked? in [alone, otherAlone] where picked.copy == kind {
            switch picked {
            case .show(let folder, _): return .show(folder)
            case .take(let folder, _): return .take(folder)
            }
        }
        return (kind == .device ? device : drive).map(Place.shows)
    }

    private func isTake(_ kind: DestinationKind) -> Bool {
        if case .take = place(of: kind) { true } else { false }
    }

    /// The folder of the Show named `name` in one Copy, or nil when that Copy is one Take, another Show or not here. A
    /// picked Show matches by its folder's name, as in the Show list, or by the Show its Takes name, so a renamed
    /// folder still matches.
    private func showFolder(_ kind: DestinationKind, show name: String) -> URL? {
        switch place(of: kind) {
        case .shows(let parent):
            parent.appending(path: name, directoryHint: .isDirectory)
        case .show(let folder):
            folder.lastPathComponent == name || ShowList.takeMetadata(in: folder).contains { $0.take.show == name } ? folder : nil
        case .take, nil:
            nil
        }
    }

    /// The Takes of the Show named `name` that one Copy has here, read only from inside the folders picked. A picked
    /// Take counts when its `Take.json` names the Show.
    private func found(_ kind: DestinationKind, show name: String) -> [(folder: URL, take: TakeMetadata)] {
        if case .take(let folder) = place(of: kind) {
            guard let take = try? TakeMetadata.read(fromTakeFolder: folder), take.show == name else { return [] }
            return [(folder, take)]
        }
        return showFolder(kind, show: name).map { ShowList.takeMetadata(in: $0) } ?? []
    }

    /// Each Take from the Copy best to play, by the rule of ShowKit's `ShowList.takes(deviceShow:driveShow:)`: a
    /// complete or Repaired Copy over one with Gaps, the Device's when both stand the same, and never a Device Take
    /// that holds only stand-ins. In Take order.
    private static func best(device: [(folder: URL, take: TakeMetadata)], drive: [(folder: URL, take: TakeMetadata)]) -> [TakeContents] {
        let order: [CopyOutcome] = [.complete, .repaired, .hasGaps, .repairFailed]
        func rank(_ outcome: CopyOutcome) -> Int { order.firstIndex(of: outcome) ?? order.count }
        var best: [Int: TakeContents] = [:]
        for (kind, found) in [(DestinationKind.device, device), (.drive, drive)] {
            for (folder, take) in found where !(kind == .device && take.standIns != nil) {
                let contents = TakeContents(metadata: take, folder: folder, copy: kind, outcome: take.outcome(ofCopy: kind))
                if let held = best[take.take], rank(held.outcome) <= rank(contents.outcome) { continue }
                best[take.take] = contents
            }
        }
        return best.values.sorted { $0.metadata.take < $1.metadata.take }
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

    /// The name of the Show picked itself, or of the picked Take's Show. A Show is named after its folder, as in the
    /// Show list. A Take's Show is named from its `Take.json`, since the Show's folder can't be read; nil when that
    /// can't be read either.
    private var aloneShowName: String? {
        switch alone {
        case .show(let folder, _): folder.lastPathComponent
        case .take(let folder, _): (try? TakeMetadata.read(fromTakeFolder: folder))?.show
        case nil: nil
        }
    }

    /// The Show of a Show or Take picked itself, in the Show list's terms. With no Take that plays, a picked Take has
    /// no Show to list.
    private func aloneSummary() -> ShowSummary? {
        guard let alone, let name = aloneShowName else { return nil }
        let takes = takes(ofShow: name).map(\.contents)
        let showFolder: URL
        var file: ShowFile?
        switch alone {
        case .show(let folder, _):
            showFolder = folder
            file = ShowFile.read(from: folder)
        case .take(let folder, _):
            guard !takes.isEmpty else { return nil }
            showFolder = folder.deletingLastPathComponent()  // named, never read
        }
        let spans = takes.map { take in
            let seconds = Double(TakeTransport.open(take).lengthFrames) / Double(max(take.sampleRate, 1))
            return (start: take.metadata.startedAt, end: take.metadata.startedAt.addingTimeInterval(seconds))
        }
        let first = spans.map(\.start).min()
        let start = file?.startedAt ?? first ?? .distantPast
        let order: [CopyOutcome] = [.complete, .repaired, .hasGaps, .repairFailed]
        func outcome(of kind: DestinationKind) -> CopyOutcome? {
            guard place(of: kind) != nil else { return nil }
            return takes.filter { $0.copy == kind }.map(\.outcome)
                .max { (order.firstIndex(of: $0) ?? 0) < (order.firstIndex(of: $1) ?? 0) } ?? .complete
        }
        return ShowSummary(
            name: name, folder: showFolder, startedAt: start, takeCount: takes.count,
            duration: spans.map(\.end).max().map { $0.timeIntervalSince(first ?? start) } ?? 0,
            deviceCopy: outcome(of: .device), driveCopy: outcome(of: .drive),
            driveCopyWritten: file?.driveCopyWritten, driveConnected: place(of: .drive) != nil)
    }

    private static func isFolder(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }
}
