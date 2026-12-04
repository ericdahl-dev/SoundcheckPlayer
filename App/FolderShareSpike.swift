#if DEBUG
import AVFAudio
import Foundation
import Observation
import OSLog
import StemFolder
import SwiftUI
#if os(iOS)
import UIKit
#endif

// SPIKE for #143, option D. NEVER MERGE.
//
// The question: when a Show's folder is shared to SoundcheckPlayer (from ShowRecorder's Share button, or from Files),
// does SoundcheckPlayer get a folder URL it can read in place? The Debug Info.plist (Spike/Info-Debug-FolderShare.plist)
// claims folders; this file reports, in plain text, what arrives. Debug builds only.

/// What the spike has received, as text for the debug sheet. Every line is also logged.
@MainActor
@Observable
final class FolderShareSpike {
    static let shared = FolderShareSpike()

    var showing = false
    private(set) var text = ""
    /// The last URL received, for "Use as SoundcheckPlayer's folder".
    private(set) var lastURL: URL?
    @ObservationIgnored private var arrivals = 0
    @ObservationIgnored private var sceneDelegateConnected = false
    @ObservationIgnored private var checkedSavedBookmark = false

    /// The scene delegate is in place, so `openInPlace` will be reported. A scene restored from an earlier install may
    /// keep its old configuration, and then only SwiftUI's `onOpenURL` reports.
    func sceneDelegateDidConnect() {
        sceneDelegateConnected = true
    }

    /// A URL arrived by `route`. The same share can arrive by two routes (the scene delegate and `onOpenURL`); each is
    /// reported on its own, since the two URLs may not carry the same access.
    func received(_ url: URL, route: String, openInPlace: Bool?, source: String?) {
        arrivals += 1
        lastURL = url
        showing = true
        let header = [
            "=== Arrival \(arrivals): \(route) ===",
            "openInPlace flag: \(openInPlace.map { $0 ? "true" : "false" } ?? "not given on this route")",
            "from app: \(source ?? "not given")",
            "scene delegate connected: \(sceneDelegateConnected ? "yes" : "no (openInPlace is then never reported)")",
        ]
        Task {
            let lines = await Task.detached { FolderShareProbe.arrival(url) }.value
            append(header + lines)
        }
    }

    /// At launch: tries the bookmark an earlier run saved, which is the real test of "can it be remembered".
    func checkSavedBookmark() {
        guard !checkedSavedBookmark else { return }
        checkedSavedBookmark = true
        guard let saved = UserDefaults.standard.data(forKey: FolderShareProbe.bookmarkKey) else { return }
        showing = true
        Task {
            let lines = await Task.detached { FolderShareProbe.savedBookmark(saved) }.value
            append(["=== Bookmark saved by an earlier run, resolved at this launch ==="] + lines)
        }
    }

    /// Hands the last URL to the app's normal "a folder was picked" path. This replaces the chosen folder.
    func useAsFolder() {
        guard let lastURL else { return }
        let library = ShowsLibrary()
        library.choose(lastURL)
        let outcome = library.problem.map { "FAILED: \($0)" }
            ?? "saved as SoundcheckPlayer's folder. Tap Done, then pull down on the list, or quit and reopen the app."
        append(["=== Handed to the normal folder path (ShowsLibrary.choose) ===", outcome])
    }

    func clear() {
        UserDefaults.standard.removeObject(forKey: FolderShareProbe.bookmarkKey)
        text = ""
        lastURL = nil
    }

    private func append(_ lines: [String]) {
        for line in lines { FolderShareProbe.log.notice("\(line, privacy: .public)") }
        text += lines.joined(separator: "\n") + "\n\n"
    }
}

/// The file checks, run off the main actor.
enum FolderShareProbe {
    static let log = Logger(subsystem: "dev.ericdahl.SoundcheckPlayer", category: "FolderShareSpike143")
    static let bookmarkKey = "spike143.bookmark"

    #if os(macOS)
    private static let creationOptions: URL.BookmarkCreationOptions = [.withSecurityScope]
    private static let resolutionOptions: URL.BookmarkResolutionOptions = [.withSecurityScope, .withoutUI]
    #else
    private static let creationOptions: URL.BookmarkCreationOptions = []
    private static let resolutionOptions: URL.BookmarkResolutionOptions = [.withoutUI]
    #endif

    static func arrival(_ url: URL) -> [String] {
        var out = [
            "url: \(url.absoluteString)",
            "path: \(url.path)",
            "is a file URL: \(yesNo(url.isFileURL))",
            "before access: \(state(of: url))",
        ]
        let started = url.startAccessingSecurityScopedResource()
        defer { if started { url.stopAccessingSecurityScopedResource() } }
        out.append("startAccessingSecurityScopedResource(): \(started)")
        out.append("after access: \(state(of: url))")
        out.append("where: \(location(of: url))")
        out.append("this app's container: \(NSHomeDirectory())")
        out += contents(of: url)
        do {
            let bookmark = try url.bookmarkData(options: creationOptions, includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(bookmark, forKey: bookmarkKey)
            out.append("bookmark: created, \(bookmark.count) bytes, saved for the next launch")
            out += resolve(bookmark, label: "bookmark resolved in this launch (weak proof; the next launch is the real test)", listing: false)
        } catch {
            out.append("bookmark: FAILED to create: \(describe(error))")
        }
        return out
    }

    static func savedBookmark(_ bookmark: Data) -> [String] {
        resolve(bookmark, label: "bookmark resolved", listing: true)
    }

    private static func resolve(_ bookmark: Data, label: String, listing: Bool) -> [String] {
        var stale = false
        let url: URL
        do {
            url = try URL(resolvingBookmarkData: bookmark, options: resolutionOptions, relativeTo: nil, bookmarkDataIsStale: &stale)
        } catch {
            return ["\(label): FAILED: \(describe(error))"]
        }
        let started = url.startAccessingSecurityScopedResource()
        defer { if started { url.stopAccessingSecurityScopedResource() } }
        var out = ["\(label): OK, stale: \(yesNo(stale)), startAccessingSecurityScopedResource(): \(started)", "resolved path: \(url.path)"]
        if listing {
            out.append("where: \(location(of: url))")
            out += contents(of: url)
        } else {
            do {
                out.append("resolved URL lists \(try FileManager.default.contentsOfDirectory(atPath: url.path).count) items")
            } catch {
                out.append("resolved URL: listing FAILED: \(describe(error))")
            }
        }
        return out
    }

    /// The folder's contents at its own level and one below, and whether a Stem can really be read.
    private static func contents(of folder: URL) -> [String] {
        let top: [URL]
        do {
            top = try list(folder)
        } catch {
            return ["list contents: FAILED: \(describe(error))", "VERDICT: can't read the folder"]
        }
        var out = ["list contents: OK, \(top.count) items: \(names(top))"]
        let folders = top.filter(isFolder)
        let topAudio = top.filter(isAudio)
        out.append("this level: Take.json \(yesNo(has("Take.json", in: top))), Show.json \(yesNo(has("Show.json", in: top))), "
            + "\(topAudio.count) audio files, \(folders.count) folders, \(bytes(top)) in files")

        var unreadable = 0, withTake = 0, belowBytes: Int64 = 0
        var belowAudio: [URL] = [], firstTakeFile: URL?
        for child in folders {
            guard let items = try? list(child) else { unreadable += 1; continue }
            if let take = items.first(where: { $0.lastPathComponent == "Take.json" }) {
                withTake += 1
                firstTakeFile = firstTakeFile ?? take
            }
            belowAudio += items.filter(isAudio)
            belowBytes += byteCount(items)
        }
        out.append("one level below: \(folders.count) folders (\(unreadable) unreadable), \(withTake) with Take.json, "
            + "\(belowAudio.count) audio files, \(ByteCountFormatter.string(fromByteCount: belowBytes, countStyle: .file)) in files")

        if let takeFile = top.first(where: { $0.lastPathComponent == "Take.json" }) ?? firstTakeFile {
            do {
                out.append("read Take.json: OK, \(try Data(contentsOf: takeFile).count) bytes (\(takeFile.deletingLastPathComponent().lastPathComponent))")
            } catch {
                out.append("read Take.json: FAILED: \(describe(error))")
            }
        }
        var audioReadable: Bool?
        if let stem = topAudio.first ?? belowAudio.first {
            do {
                let file = try AVAudioFile(forReading: stem)
                out.append("read audio: OK, \(stem.lastPathComponent), \(Int(file.fileFormat.sampleRate)) Hz, "
                    + "\(file.fileFormat.channelCount) ch, \(file.length) frames")
                audioReadable = true
            } catch {
                out.append("read audio: FAILED, \(stem.lastPathComponent): \(describe(error))")
                audioReadable = false
            }
        } else {
            out.append("read audio: no audio file at this level or one below")
        }

        let copy = isInsideOwnContainer(folder)
        if audioReadable == true {
            out.append(copy ? "VERDICT: readable, but it is A COPY inside this app's container"
                : "VERDICT: readable IN PLACE (not in this app's container)")
        } else if audioReadable == false {
            out.append("VERDICT: the folder lists, but a Stem can't be read")
        } else {
            out.append("VERDICT: the folder lists\(copy ? " (A COPY inside this app's container)" : " in place"), but no Stem was found to read")
        }
        return out
    }

    // MARK: Small helpers

    private static func list(_ folder: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey])
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    private static func isFolder(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
    }

    private static func isAudio(_ url: URL) -> Bool {
        StemFolderScan.audioExtensions.contains(url.pathExtension.lowercased())
    }

    private static func has(_ name: String, in items: [URL]) -> Bool {
        items.contains { $0.lastPathComponent == name }
    }

    private static func names(_ items: [URL]) -> String {
        let first = items.prefix(8).map(\.lastPathComponent).joined(separator: ", ")
        return items.count > 8 ? first + ", …" : first
    }

    private static func byteCount(_ items: [URL]) -> Int64 {
        items.reduce(0) { $0 + Int64((try? $1.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
    }

    private static func bytes(_ items: [URL]) -> String {
        ByteCountFormatter.string(fromByteCount: byteCount(items), countStyle: .file)
    }

    private static func state(of url: URL) -> String {
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        return "exists \(yesNo(exists)), is a directory \(yesNo(isDirectory.boolValue)), "
            + "readable \(yesNo(FileManager.default.isReadableFile(atPath: url.path))), "
            + "writable \(yesNo(FileManager.default.isWritableFile(atPath: url.path)))"
    }

    /// The path without the "/private" that some URLs carry and others don't.
    private static func plainPath(_ path: String) -> String {
        path.hasPrefix("/private/") ? String(path.dropFirst("/private".count)) : path
    }

    private static func isInsideOwnContainer(_ url: URL) -> Bool {
        let home = plainPath(URL(fileURLWithPath: NSHomeDirectory()).standardizedFileURL.path)
        let path = plainPath(url.standardizedFileURL.path)
        return path == home || path.hasPrefix(home + "/")
    }

    private static func location(of url: URL) -> String {
        let path = plainPath(url.standardizedFileURL.path)
        if isInsideOwnContainer(url) {
            if path.contains("/Documents/Inbox") { return "A COPY: this app's Documents/Inbox" }
            if path.contains("/tmp/") || path.hasSuffix("/tmp") { return "A COPY: this app's tmp folder" }
            return "A COPY: inside this app's own container"
        }
        if path.contains("/Containers/Data/Application/") { return "IN PLACE: another app's container on this device" }
        if path.contains("/File Provider Storage") { return "IN PLACE: On My iPhone (File Provider Storage)" }
        if path.contains("/Mobile Documents/") { return "IN PLACE: iCloud Drive" }
        if path.contains("/Containers/Shared/AppGroup/") { return "IN PLACE: a shared container (a file provider or app group)" }
        if path.contains("/Library/LiveFiles/") || path.hasPrefix("/Volumes/") { return "IN PLACE: an external Drive" }
        if path.contains("/Library/Containers/") { return "IN PLACE: another app's container on this Mac" }
        return "OUTSIDE this app's container (in place, somewhere this spike has no name for)"
    }

    private static func describe(_ error: any Error) -> String {
        let ns = error as NSError
        return "\(ns.localizedDescription) (\(ns.domain) \(ns.code))"
    }

    private static func yesNo(_ value: Bool) -> String { value ? "yes" : "no" }
}

// MARK: The debug sheet and its one hook

extension View {
    /// SPIKE #143: reports any folder URL the app is asked to open, on a plain debug sheet.
    func folderShareSpike() -> some View { modifier(FolderShareSpikeModifier()) }
}

private struct FolderShareSpikeModifier: ViewModifier {
    @State private var spike = FolderShareSpike.shared

    func body(content: Content) -> some View {
        @Bindable var spike = spike
        content
            .onOpenURL { url in spike.received(url, route: "SwiftUI onOpenURL", openInPlace: nil, source: nil) }
            .task { spike.checkSavedBookmark() }
            .sheet(isPresented: $spike.showing) { FolderShareSpikeSheet(spike: spike) }
    }
}

private struct FolderShareSpikeSheet: View {
    let spike: FolderShareSpike

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(spike.text.isEmpty ? "Reading the folder…" : spike.text)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .navigationTitle("Spike #143: shared folder")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { ShareLink(item: spike.text) }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { spike.showing = false } }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    #if os(iOS)
                    Button("Copy the text") { UIPasteboard.general.string = spike.text }
                    #endif
                    Button("Use as SoundcheckPlayer's folder (replaces the chosen one)") { spike.useAsFolder() }
                        .disabled(spike.lastURL == nil)
                    Button("Clear, and forget the spike's bookmark", role: .destructive) { spike.clear() }
                }
                .buttonStyle(.bordered)
                .padding()
                .frame(maxWidth: .infinity)
                .background(.bar)
            }
        }
        #if os(macOS)
        .frame(minWidth: 620, minHeight: 520)
        #endif
    }
}

// MARK: The scene delegate (iOS), for `openInPlace`

#if os(iOS)
/// Gives each scene the spike's delegate. SwiftUI still makes and owns the window.
final class FolderShareSpikeAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = FolderShareSpikeSceneDelegate.self
        return configuration
    }
}

/// Reads what UIKit says about each URL: `openInPlace` and the app it came from, which `onOpenURL` doesn't pass on.
final class FolderShareSpikeSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        FolderShareSpike.shared.sceneDelegateDidConnect()
        report(connectionOptions.urlContexts, route: "scene delegate, app launched by the share (connectionOptions.urlContexts)")
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        report(URLContexts, route: "scene delegate, app already running (scene(_:openURLContexts:))")
    }

    private func report(_ contexts: Set<UIOpenURLContext>, route: String) {
        for context in contexts {
            FolderShareSpike.shared.received(context.url, route: route, openInPlace: context.options.openInPlace,
                                             source: context.options.sourceApplication)
        }
    }
}
#endif
#endif
