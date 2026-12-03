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
                                        StemFolderView(folder: folder, library: library, player: player, flow: routing.flow)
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
                                    NavigationLink(show.name) { TakesView(show: show, library: library, player: player, flow: routing.flow) }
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

/// A Show's Takes, each with Play and Pause.
struct TakesView: View {
    let show: ShowSummary
    let library: ShowsLibrary
    let player: Player
    let flow: StartFlow
    @State private var takes: [ShowTake] = []

    var body: some View {
        List {
            ForEach(takes, id: \.contents.folder) { showTake in
                let take = showTake.contents
                let current = player.takeFolder == take.folder
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Take \(take.metadata.take)").font(.headline)
                        Text("\(take.stems.count) Stems").foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            if current { player.togglePause() } else { play(showTake) }
                        } label: {
                            PlayLabel(playing: current && player.isPlaying, reading: flow.step == .reading(take.folder))
                        }
                        .buttonStyle(.borderless)
                        .disabled(flow.step == .reading(take.folder))
                        .accessibilityLabel("\(current && player.isPlaying ? "Pause" : "Play") Take \(take.metadata.take)")
                    }
                    if current {
                        JumpBar(player: player)
                    }
                    StartStatus(flow: flow, player: player, folder: take.folder)
                }
            }
        }
        .modifier(StartDialog(flow: flow))
        .navigationTitle(show.name)
        .task {
            let opened = await library.takes(of: show)
            opened.access?.end()  // only listing; playing opens the folder again and holds it
            takes = opened.takes
        }
    }

    /// Plays through the start flow (#32): at once, or after asking to switch the Mixer's inputs.
    private func play(_ take: ShowTake) {
        Task { await flow.play(take.contents.folder, stems: take.contents.stems.map(\.usbChannels)) { start(take) } }
    }

    private func start(_ take: ShowTake) {
        Task {
            let opened = await library.takes(of: show)
            player.play(take, access: opened.access)
        }
    }
}

/// A folder of Stems from a DAW (#23): each file with the channel it plays on, and Play. The channels come from the
/// automatic rules for now; changing them is the next slice.
struct StemFolderView: View {
    let folder: StemFolderSummary
    let library: ShowsLibrary
    let player: Player
    let flow: StartFlow
    @State private var assignments: [ChannelAssignment] = []

    private var current: Bool { player.takeFolder == folder.folder }

    var body: some View {
        List {
            Section {
                HStack {
                    Text("\(folder.files.count) Stems").font(.headline)
                    Spacer()
                    Button {
                        if current { player.togglePause() } else { play() }
                    } label: {
                        PlayLabel(playing: current && player.isPlaying, reading: flow.step == .reading(folder.folder))
                    }
                    .buttonStyle(.borderless)
                    .disabled(assignments.isEmpty || flow.step == .reading(folder.folder))
                    .accessibilityLabel(current && player.isPlaying ? "Pause" : "Play")
                }
                if current { JumpBar(player: player) }
                StartStatus(flow: flow, player: player, folder: folder.folder)
            }
            Section("Channels") {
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
        }
        .modifier(StartDialog(flow: flow))
        .navigationTitle(folder.name)
        .task { assignments = await library.assignments(for: folder) }
    }

    private func play() {
        Task { await flow.play(folder.folder, stems: assignments.map(\.channels)) { start() } }
    }

    private func start() {
        Task { player.play(folder, assignments: assignments, access: await library.openFolder()) }
    }
}

/// Play or Pause, with a spinner while the Mixer is read (#32).
struct PlayLabel: View {
    let playing: Bool
    let reading: Bool

    var body: some View {
        Group {
            if reading { ProgressView() } else { Image(systemName: playing ? "pause.fill" : "play.fill").font(.title2) }
        }
        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
    }
}

/// The status line and the start's notice, only under the row that's loaded (#32).
struct StartStatus: View {
    let flow: StartFlow
    let player: Player
    let folder: URL

    var body: some View {
        if case .playing(folder, let notice) = flow.step {
            ForEach([notice, player.status].compactMap { $0 }, id: \.self) { line in
                Text(line).font(.footnote).foregroundStyle(.secondary)
            }
        }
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

/// The position, jumps to the start and between Markers, and each Marker to jump to (#4).
struct JumpBar: View {
    let player: Player

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 20) {
                Text(clock(player.seconds)).monospacedDigit()
                if player.lengthSeconds > 0 {
                    Text("of \(clock(player.lengthSeconds))").monospacedDigit().foregroundStyle(.secondary)
                }
                Spacer()
                Button { player.jumpToStart() } label: { Image(systemName: "backward.end.fill").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                    .accessibilityLabel("Jump to the start")
                if !player.markers.isEmpty {
                    Button { player.previousMarker() } label: { Image(systemName: "chevron.backward.2").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                        .accessibilityLabel("Previous Marker")
                    Button { player.nextMarker() } label: { Image(systemName: "chevron.forward.2").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                        .accessibilityLabel("Next Marker")
                }
            }
            .buttonStyle(.borderless)
            if !player.markers.isEmpty {
                ForEach(Array(player.markers.enumerated()), id: \.offset) { _, marker in
                    Button {
                        player.jump(toFrame: marker.position)
                    } label: {
                        HStack {
                            Image(systemName: "flag.fill").foregroundStyle(.orange)
                            Text(marker.name.isEmpty ? "Marker" : marker.name)
                            Spacer()
                            Text(clock(Double(marker.position) / player.sampleRate)).monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    private func clock(_ seconds: Double) -> String {
        let whole = Int(seconds)
        return String(format: "%d:%02d", whole / 60, whole % 60)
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
