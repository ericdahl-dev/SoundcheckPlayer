import AVFAudio
import Destinations
import Foundation
import Observation
import ShowLink
import Shows
import ShowTakes
import StemFolder

/// The folder the operator chose in Files (#3, #23): a DAW's folder of Stems, a folder of such folders, or
/// ShowRecorder's (On My iPhone > ShowRecorder, or its Drive folder), or one holding both. ShowRecorder's Shows are
/// read from each Copy there by ShowRecorderFolder (#5), everything else that holds audio by StemFolderScan. Remembered
/// with a security-scoped bookmark, the same way ShowRecorder remembers its Drive folder. An optional second folder
/// holds the ShowRecorder Copy the first lacks (#46), such as the Drive when the first is On My iPhone › ShowRecorder.
@MainActor
@Observable
final class ShowsLibrary {
    private(set) var shows: [ShowSummary] = []
    /// Folders of Stems that aren't ShowRecorder's: DAW exports (#23).
    private(set) var stemFolders: [StemFolderSummary] = []
    /// The Takes to list at once when the folder is one Show's or one Take's (#143), under `shows.first`. Nil for a
    /// folder of Shows.
    private(set) var aloneTakes: [ShowTake]?
    /// What to say when the folder gives nothing to play; nil when it does.
    private(set) var emptyNote: String?
    private(set) var folderName: String?
    /// The remembered folder's name when it was chosen but can't be opened: a Drive unplugged or still mounting, or the
    /// folder moved or deleted (#209). Nil when it can be read, or when none was chosen.
    private(set) var unreachableFolder: String?
    private(set) var problem: String?
    private(set) var isLoading = false
    /// The ShowRecorder Copy the folder lacks, for the optional second folder (#46): nil when it holds both Copies, or
    /// no ShowRecorder Shows at all.
    private(set) var missingCopy: DestinationKind?
    /// The second folder's name, when one is chosen.
    private(set) var otherFolderName: String?

    @ObservationIgnored let store = DriveFolderStore(storage: UserDefaultsBookmarkStorage(key: "showsFolder"))
    /// The second folder, holding the Copy the first lacks (#46), remembered the same way.
    @ObservationIgnored let otherStore = DriveFolderStore(storage: UserDefaultsBookmarkStorage(key: "otherCopyFolder"))

    var hasFolder: Bool { folderName != nil }

    func choose(_ url: URL) {
        do {
            try store.choose(url)
            problem = nil
        } catch {
            problem = "That folder couldn't be opened. Choose it again, or choose another folder."
            return
        }
        otherStore.forget()  // it held the Copy this folder lacked, which may be another one now
        Task { await reload() }
    }

    /// Chooses the second folder, for the ShowRecorder Copy the first one lacks (#46).
    func chooseOther(_ url: URL) {
        do {
            try otherStore.choose(url)
            problem = nil
        } catch {
            problem = "That folder couldn't be opened. Choose it again, or choose another folder."
            return
        }
        Task { await reload() }
    }

    func forgetOther() {
        otherStore.forget()
        Task { await reload() }
    }

    /// Reads run one at a time, in the order asked (Eric's review, 2026-12-20).
    @ObservationIgnored private let reads = SerialReads()

    /// Reads the folder again. Reloads run one at a time, in the order asked, so a Show link's reload, a folder
    /// choice's and a pull to refresh can't overlap. Each one applies what it read, and none is skipped for a newer one:
    /// it returns only once its own read, begun after the call, is on screen, so a Show link is never decided on an
    /// older listing (Reality Checker, #207). A read that follows applies after it, so the newest listing stays.
    /// `isLoading` stays on from the first reload asked until the last one queued has applied, with no gap between
    /// them, so a spinner, and the folder pickers' starts keyed on it, don't flicker off and on (Reality Checker, #207).
    func reload() async {
        isLoading = true
        await reads.run { await self.read() }
        isLoading = reads.pending > 0
    }

    private func read() async {
        let (store, otherStore) = (store, otherStore)
        let found: (shows: [ShowSummary], folders: [StemFolderSummary], name: String?, missing: DestinationKind?, other: String?,
                    alone: [ShowTake]?, note: String?, unreachable: String?)
            = await Task.detached {
                guard let access = store.beginAccess() else {
                    // Asked only here, so a folder that opens isn't looked up twice on a slow Drive.
                    var unreachable: String?
                    if case .unavailable(.notConnected(let name)) = store.status() { unreachable = name }
                    return ([], [], nil, nil, nil, nil, nil, unreachable)
                }
                let other = otherStore.beginAccess()
                defer { access.end(); other?.end() }
                let missing = ShowRecorderFolder(picked: access.folder).missingCopy
                let otherName = other.map { DriveFolderStore.shownName(of: $0.folder) ?? $0.folder.lastPathComponent }
                let folder = ShowRecorderFolder(picked: access.folder, other: other?.folder)
                let stems = StemFolderScan.stemFolders(in: access.folder)
                let name = access.folder.lastPathComponent
                return (folder.shows(), stems, name, missing, otherName,
                        folder.aloneTakes(), folder.emptyNote(named: name, hasStems: !stems.isEmpty), nil)
            }.value
        shows = found.shows
        stemFolders = found.folders
        aloneTakes = found.alone
        emptyNote = found.note
        folderName = found.name
        missingCopy = found.missing
        otherFolderName = found.other
        unreachableFolder = found.unreachable
    }

    /// The Takes of `show`, each opened from the Copy best to play (one without Gaps when there is one, #5), with the
    /// folder held open for as long as it plays.
    func takes(of show: ShowSummary) async -> (takes: [ShowTake], access: DriveAccess?) {
        let (store, otherStore) = (store, otherStore)
        return await Task.detached {
            guard let access = store.beginAccess() else { return ([], nil) }
            // The second folder (#46) is held open with the first, for as long as the Take plays.
            let other = otherStore.beginAccess()
            let both = DriveAccess(folder: access.folder, stop: { access.end(); other?.end() })
            return (ShowRecorderFolder(picked: access.folder, other: other?.folder).takes(ofShow: show.name), both)
        }.value
    }

    /// The picked folder, held open, for playing a folder of Stems in it.
    func openFolder() async -> DriveAccess? {
        let store = store
        return await Task.detached { store.beginAccess() }.value
    }

    /// The channels for `folder`'s files (#23, #33): the automatic rules, then the operator's saved channels. A file
    /// that can't be opened counts as mono; playing it then says what's wrong.
    func assignments(for folder: StemFolderSummary) async -> [ChannelAssignment] {
        let store = store
        return await Task.detached {
            let access = store.beginAccess()
            defer { access?.end() }
            return ChannelMapping(probe: AudioFileProbe(), store: SavedMappingStore(defaults: .standard))
                .load(folder.folder, files: folder.files).assignments
        }.value
    }

    /// The mapping screen's data (#23): `folder`'s mapping checked against `outputCount` (32 with no interface), and
    /// each file's channel count, so a stereo file is offered pairs.
    func mapping(for folder: StemFolderSummary, outputCount: Int?) async -> (mapping: StemMapping, channelCounts: [String: Int]) {
        let store = store
        return await Task.detached {
            let access = store.beginAccess()
            defer { access?.end() }
            let probe = AudioFileProbe()
            let counts = Dictionary(folder.files.map { ($0.lastPathComponent, probe.format(of: $0)?.channelCount ?? 1) },
                                    uniquingKeysWith: { first, _ in first })
            let mapping = ChannelMapping(probe: probe, store: SavedMappingStore(defaults: .standard))
                .load(folder.folder, files: folder.files, outputCount: outputCount)
            return (mapping, counts)
        }.value
    }

    /// Saves the operator's channels for one file (#23); none means it doesn't play. If the folder can't be written,
    /// the app's copy is still kept (ADR 0001).
    func save(channels: [Int], for file: String, in folder: StemFolderSummary) async {
        await withMapping { try? $0.save(channels: channels, for: file, in: folder.folder) }
    }

    /// "Reset to automatic" (#23): the saved channels are cleared, in the app and in the folder.
    func resetToAutomatic(_ folder: StemFolderSummary) async {
        await withMapping { try? $0.resetToAutomatic(folder.folder) }
    }

    private func withMapping(_ body: @escaping @Sendable (ChannelMapping) -> Void) async {
        let store = store
        await Task.detached {
            let access = store.beginAccess()
            defer { access?.end() }
            body(ChannelMapping(probe: AudioFileProbe(), store: SavedMappingStore(defaults: .standard)))
        }.value
    }
}

/// A file's channel count and rate, from Apple's file reader.
struct AudioFileProbe: StemProbe {
    func format(of file: URL) -> StemFileFormat? {
        (try? AVAudioFile(forReading: file)).map {
            StemFileFormat(channelCount: Int($0.fileFormat.channelCount), sampleRate: $0.fileFormat.sampleRate)
        }
    }
}
