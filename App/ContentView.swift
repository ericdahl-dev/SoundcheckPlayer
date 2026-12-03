import MixerLink
import MixerSwitch
import Shows
import ShowTakes
import StemFolder
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
import UniformTypeIdentifiers

/// Pick a folder, then a folder of Stems or a ShowRecorder Show and Take, and play it into the mixer (#3, #23).
/// Worded for people who've never used ShowRecorder: its Shows are one kind of thing in the folder, not a requirement.
struct ContentView: View {
    @State private var library = ShowsLibrary()
    @State private var player = Player()
    @State private var routing = MixerRouting()
    @State private var choosingFolder = false
    @State private var showingMixer = false

    var body: some View {
        NavigationStack {
            Group {
                if library.hasFolder {
                    List {
                        if library.shows.isEmpty, library.stemFolders.isEmpty {
                            if library.isLoading {
                                ProgressView("Looking for Stems…")
                            } else {
                                Text("No Stems in \(library.folderName ?? "this folder"). Choose the folder your DAW exported the Stems to.")
                                    .foregroundStyle(.secondary)
                                Button("Choose another folder") { choosingFolder = true }
                            }
                        }
                        if !library.stemFolders.isEmpty {
                            Section("Stems") {
                                ForEach(library.stemFolders) { folder in
                                    NavigationLink {
                                        StemFolderView(folder: folder, library: library, player: player, routing: routing)
                                    } label: {
                                        HStack {
                                            Text(folder.name)
                                            Spacer()
                                            Text("\(folder.files.count) Stems").foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                        if !library.shows.isEmpty {
                            Section("ShowRecorder Shows") {
                                ForEach(library.shows) { show in
                                    NavigationLink(show.name) { TakesView(show: show, library: library, player: player, routing: routing) }
                                }
                            }
                        }
                        if let missing = library.missingCopy {
                            OtherCopyFolderSection(library: library, missing: missing)
                        }
                    }
                    .refreshable { await library.reload() }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "folder.badge.questionmark").font(.system(size: 48)).foregroundStyle(.tint)
                        Text("Where are your Stems?").font(.title2.bold())
                        Text("SoundcheckPlayer plays multitrack Stems back into your mixer over USB, for a virtual soundcheck.")
                            .multilineTextAlignment(.center)
                        Text("Choose the folder your DAW exported the Stems to, or a folder of such folders.")
                            .multilineTextAlignment(.center).foregroundStyle(.secondary)
                        Text(Self.showRecorderHint)
                            .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
                        Button("Choose folder") { choosingFolder = true }.buttonStyle(.borderedProminent)
                    }
                    .padding(24)
                    .frame(maxWidth: 520)
                }
            }
            .navigationTitle("SoundcheckPlayer")
            .toolbar {
                if library.hasFolder {
                    Button("Folder") { choosingFolder = true }
                }
                Button("Mixer") { showingMixer = true }
                #if os(macOS)
                OutputMenu(outputs: player.outputs)
                #endif
            }
            .sheet(isPresented: $showingMixer) { MixerView(routing: routing) }
            .fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) { result in
                if case .success(let url) = result { library.choose(url) }
            }
            .task { await library.reload() }
            .safeAreaInset(edge: .top) { RestoreBanner(routing: routing, player: player) }
            .safeAreaInset(edge: .bottom) {
                if let problem = library.problem { Text(problem).font(.footnote).foregroundStyle(.red).padding() }
            }
        }
    }

    /// Where ShowRecorder keeps its Shows on this platform.
    private static var showRecorderHint: String {
        #if os(macOS)
        return "Recording with ShowRecorder? Choose its Drive folder to play its Shows too."
        #else
        let place = UIDevice.current.userInterfaceIdiom == .pad ? "On My iPad" : "On My iPhone"
        return "Recording with ShowRecorder? Choose \(place) › ShowRecorder, or its Drive folder, to play its Shows too."
        #endif
    }
}

/// A Show's Takes, each with its length, when it was recorded and its Markers (#37); choosing one opens the player
/// screen (#25).
struct TakesView: View {
    let show: ShowSummary
    let library: ShowsLibrary
    let player: Player
    let routing: MixerRouting
    @State private var takes: [ShowTake] = []

    var body: some View {
        List {
            ForEach(takes, id: \.contents.folder) { showTake in
                NavigationLink {
                    PlayerScreen(content: PlayerContent(take: showTake, show: show.name), player: player, routing: routing) {
                        play(showTake)
                    }
                } label: {
                    TakeRow(take: showTake, isPlaying: player.takeFolder == showTake.contents.folder && player.isPlaying)
                }
            }
        }
        .navigationTitle(show.name)
        .task {
            let opened = await library.takes(of: show)
            opened.access?.end()  // only listing; playing opens the folder again and holds it
            takes = opened.takes
        }
    }

    /// Plays through the start flow (#32): at once, or after asking to switch the Mixer's inputs.
    private func play(_ take: ShowTake) {
        Task { await routing.flow.play(take.contents.folder, stems: take.contents.stems.map(\.usbChannels)) { start(take) } }
    }

    private func start(_ take: ShowTake) {
        Task {
            let opened = await library.takes(of: show)
            player.play(take, access: opened.access)
        }
    }
}

/// One Take in the library (#37): its number, and its length, when it was recorded and how many Markers it has.
struct TakeRow: View {
    let take: ShowTake
    let isPlaying: Bool

    var body: some View {
        let contents = take.contents
        let seconds = Int(Double(TakeTransport.open(contents).lengthFrames) / Double(max(contents.sampleRate, 1)))
        let markers = contents.markers.count
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("Take \(contents.metadata.take)").font(.headline)
                if isPlaying {
                    Image(systemName: "speaker.wave.2.fill").foregroundStyle(.tint).accessibilityLabel("Playing")
                }
                Spacer()
                Text("\(contents.stems.count) Stems").font(.callout).foregroundStyle(.secondary)
            }
            Text("\(seconds / 60):\(String(format: "%02d", seconds % 60)) · \(contents.metadata.startedAt.formatted(date: .abbreviated, time: .shortened)) · \(markers == 0 ? "No Markers" : markers == 1 ? "1 Marker" : "\(markers) Markers")")
                .font(.callout).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

/// A folder of Stems from a DAW (#23), on the player screen (#25), with each file and the channel it plays on a tap
/// away. The channels come from the automatic rules and the operator's saved mapping.
struct StemFolderView: View {
    let folder: StemFolderSummary
    let library: ShowsLibrary
    let player: Player
    let routing: MixerRouting
    @State private var assignments: [ChannelAssignment] = []
    @State private var showingChannels = false

    var body: some View {
        PlayerScreen(content: content, player: player, routing: routing) { play() }
            .toolbar {
                Button("Channels") { showingChannels = true }
            }
            .sheet(isPresented: $showingChannels) { channels }
            .task { assignments = await library.assignments(for: folder) }
    }

    private var content: PlayerContent {
        PlayerContent(title: folder.name, subtitle: "\(folder.files.count) Stems", folder: folder.folder,
                      stems: assignments.filter { !$0.channels.isEmpty }.map {
                          .init(name: ($0.file as NSString).deletingPathExtension, usbChannels: $0.channels)
                      })
    }

    private var channels: some View {
        NavigationStack {
            List {
                ForEach(assignments, id: \.file) { assignment in
                    HStack {
                        Text(assignment.channels.isEmpty ? "–" : assignment.channels.map(String.init).joined(separator: "-"))
                            .monospacedDigit().frame(minWidth: 44, alignment: .leading)
                            .accessibilityLabel(ChannelWording.spoken(assignment.channels))
                        VStack(alignment: .leading) {
                            Text(assignment.file)
                            if let why = ChannelWording.note(assignment) {
                                Text(why).font(.footnote).foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Channels")
            .toolbar { Button("Done") { showingChannels = false } }
        }
    }

    private func play() {
        guard !assignments.isEmpty else { return }
        Task { await routing.flow.play(folder.folder, stems: assignments.map(\.channels)) { start() } }
    }

    private func start() {
        Task { player.play(folder, assignments: assignments, access: await library.openFolder()) }
    }
}

/// Asks before switching the Mixer's inputs to USB, the same for a Take and a folder of Stems (#32).
struct StartDialog: ViewModifier {
    let flow: StartFlow

    private var change: USBReturnRouting? {
        if case .asking(_, let change) = flow.step { change } else { nil }
    }

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Switch \(change?.summary ?? "") to USB?",
            isPresented: Binding(get: { change != nil }, set: { if !$0 { flow.cancel() } }),
            titleVisibility: .visible
        ) {
            Button("Switch and play") { Task { await flow.switchAndPlay() } }
            Button("Play without switching") { flow.playWithoutSwitching() }
            Button("Cancel", role: .cancel) { flow.cancel() }
        } message: {
            Text("Those channels will play the Stems instead of their inputs until you restore them.")
        }
    }
}

/// Offers to put the Mixer's inputs back while a switch is pending and nothing plays (#8): after playback, and at
/// launch after a crash.
struct RestoreBanner: View {
    let routing: MixerRouting
    let player: Player

    var body: some View {
        if let pending = routing.pending, !player.isPlaying {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.black)
                VStack(alignment: .leading, spacing: 2) {
                    let summary = pending.change.summary
                    let plural = summary.hasPrefix("Channels") || summary.contains(" and ")
                    Text("\(summary) \(plural ? "are" : "is") still playing from USB.").font(.subheadline)
                    if let problem = routing.restoreProblem {
                        Text(problem).font(.footnote)
                    }
                }
                .foregroundStyle(.black)
                Spacer()
                Button {
                    Task { await routing.restore() }
                } label: {
                    if routing.isRestoring { ProgressView() } else { Text("Restore") }
                }
                .buttonStyle(.borderedProminent)
                .disabled(routing.isRestoring)
                Menu {
                    Button("I put them back myself") { routing.forgetPending() }
                } label: { Image(systemName: "ellipsis.circle").foregroundStyle(.black).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                .accessibilityLabel("More")
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.yellow)
        }
    }
}

/// The Mixer's address, with Find Mixers on the current network.
struct MixerView: View {
    @Bindable var routing: MixerRouting
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("X-Air mixer (XR18, MR18)") {
                    TextField("Address", text: $routing.address)
                        .autocorrectionDisabled()
                    Button("Use the XR18's own Wi-Fi (\(MixerRouting.xr18WiFi))") { routing.address = MixerRouting.xr18WiFi }
                    Button(routing.isSearching ? "Finding mixers…" : "Find mixers") { Task { await routing.findMixers() } }
                        .disabled(routing.isSearching)
                    ForEach(routing.found, id: \.host) { mixer in
                        Button("\(mixer.identity.networkName) (\(mixer.identity.model)) at \(mixer.host)") { routing.address = mixer.host }
                    }
                    if let searchMessage = routing.searchMessage {
                        Text(searchMessage).font(.footnote)
                    }
                }
                if let message = routing.message {
                    Section("Last switch") { Text(message).font(.footnote) }
                }
            }
            .navigationTitle("Mixer")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

#Preview {
    ContentView()
}
