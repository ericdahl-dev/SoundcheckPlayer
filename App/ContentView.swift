import MixerLink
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

/// A Show's Takes, each with Play and Pause.
struct TakesView: View {
    let show: ShowSummary
    let library: ShowsLibrary
    let player: Player
    let routing: MixerRouting
    @State private var takes: [ShowTake] = []
    /// A switch waiting for the operator's yes, and the Take it's for.
    @State private var asking: (take: ShowTake, read: USBReturnRouting, change: USBReturnRouting)?
    @State private var note: String?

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
                            Image(systemName: current && player.isPlaying ? "pause.fill" : "play.fill").font(.title2)
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("\(current && player.isPlaying ? "Pause" : "Play") Take \(take.metadata.take)")
                    }
                    if current {
                        JumpBar(player: player)
                    }
                    if current || player.takeFolder == nil, let status = player.status {
                        Text(status).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let note { Text(note).font(.footnote).foregroundStyle(.secondary).padding() }
        }
        .confirmationDialog(
            asking.map { "Switch \($0.change.summary) to USB?" } ?? "",
            isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }),
            titleVisibility: .visible
        ) {
            if let asking {
                Button("Switch and play") {
                    Task {
                        await routing.apply(read: asking.read, change: asking.change)
                        start(asking.take)
                    }
                }
                Button("Play without switching") { start(asking.take) }
            }
            Button("Cancel", role: .cancel) { asking = nil }
        } message: {
            Text("Those channels will play the Stems instead of their inputs until you restore them.")
        }
        .navigationTitle(show.name)
        .task {
            let opened = await library.takes(of: show)
            opened.access?.end()  // only listing; playing opens the folder again and holds it
            takes = opened.takes
        }
        .onDisappear { player.stop() }
    }

    /// Asks to switch the Mixer's inputs for this Take first, when anything needs switching.
    private func play(_ take: ShowTake) {
        Task {
            switch await routing.plan(stems: take.contents.stems.map(\.usbChannels)) {
            case .switchNeeded(let read, let change): asking = (take, read, change)
            case .nothingToSwitch: note = nil; start(take)
            case .unreachable(let why): note = why + " Playing without switching."; start(take)
            case .notSetUp(let handSet): note = handSet; start(take)
            }
        }
    }

    private func start(_ take: ShowTake) {
        asking = nil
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
    let routing: MixerRouting
    @State private var assignments: [ChannelAssignment] = []
    @State private var asking: (read: USBReturnRouting, change: USBReturnRouting)?
    @State private var note: String?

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
                        Image(systemName: current && player.isPlaying ? "pause.fill" : "play.fill").font(.title2)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .disabled(assignments.isEmpty)
                    .accessibilityLabel(current && player.isPlaying ? "Pause" : "Play")
                }
                if current { JumpBar(player: player) }
                if let status = player.status, current || player.takeFolder == nil {
                    Text(status).font(.footnote).foregroundStyle(.secondary)
                }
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
        .safeAreaInset(edge: .bottom) {
            if let note { Text(note).font(.footnote).foregroundStyle(.secondary).padding() }
        }
        .confirmationDialog(
            asking.map { "Switch \($0.change.summary) to USB?" } ?? "",
            isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }),
            titleVisibility: .visible
        ) {
            if let asking {
                Button("Switch and play") {
                    Task {
                        await routing.apply(read: asking.read, change: asking.change)
                        start()
                    }
                }
                Button("Play without switching") { start() }
            }
            Button("Cancel", role: .cancel) { asking = nil }
        } message: {
            Text("Those channels will play the Stems instead of their inputs until you restore them.")
        }
        .navigationTitle(folder.name)
        .task { assignments = await library.assignments(for: folder) }
        .onDisappear { player.stop() }
    }

    private func play() {
        Task {
            switch await routing.plan(stems: assignments.map(\.channels)) {
            case .switchNeeded(let read, let change): asking = (read, change)
            case .nothingToSwitch: note = nil; start()
            case .unreachable(let why): note = why + " Playing without switching."; start()
            case .notSetUp(let handSet): note = handSet; start()
            }
        }
    }

    private func start() {
        asking = nil
        Task { player.play(folder, assignments: assignments, access: await library.openFolder()) }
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
