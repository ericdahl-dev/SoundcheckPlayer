import Appearance
import Availability
import MixerLink
import MixerSwitch
import ShowLink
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
    /// Which folder the one folder picker is choosing: the main folder, or the Copy it lacks (a "not found" note's
    /// next step, or `OtherCopyFolderSection`'s buttons). One picker, the only `fileImporter` in the app, since two on
    /// nested views can keep each other from showing.
    @State private var choosing = false
    @State private var choosingFor = FolderChoice.main
    @State private var showingSettings = false
    /// The Show list's screens, opened by a row or by a Show link from ShowRecorder.
    @State private var path: [ShowRoute] = []
    /// Bumped by a Show link that opens a Show, so the stack is built again: it pops a player screen pushed from a row,
    /// which the path doesn't hold, and reads the Show's Takes again even when that Show was already open.
    @State private var stackID = 0
    @State private var openSheets = OpenSheets()
    @State private var linkCenter = ShowLinkCenter()
    /// A "not found" note is showing, with its own ShowRecorder button.
    private var notFoundShown: Bool {
        if case .notFound? = linkCenter.message { true } else { false }
    }
    /// The "not found" note's own button is "Also use ShowRecorder's ... folder".
    private var offersOtherCopy: Bool {
        if case .notFound(_, .chooseOtherCopy)? = linkCenter.message { true } else { false }
    }
    /// The newest Show link, and a count that moves with each one so only the newest is handled.
    @State private var pendingLink: ShowLinkRequest?
    @State private var linkSerial = 0
    /// A Show link that came before any folder was chosen, asked again once one is. In memory only (Eric, 2026-12-20).
    @State private var awaitingFolder: ShowLinkRequest?

    enum FolderChoice { case main, otherCopy }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if library.hasFolder {
                    List {
                        if let note = library.emptyNote {
                            if library.isLoading {
                                ProgressView("Looking for Stems…")
                            } else {
                                Text(note).foregroundStyle(.secondary)
                                Button("Choose another folder") { choose(.main) }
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
                        if let takes = library.aloneTakes, let show = library.shows.first {
                            // One Show's folder or one Take's was picked (#143): its Takes are listed at once.
                            if !takes.isEmpty {
                                let starter = TakeStarter(show: show, library: library, player: player, routing: routing)
                                Section(show.name) {
                                    TakeRows(show: show.name, takes: takes, player: player, routing: routing) { starter.play($0) }
                                }
                            }
                        } else if !library.shows.isEmpty {
                            Section {
                                ForEach(library.shows) { show in
                                    NavigationLink(show.name, value: ShowRoute(name: show.name))
                                }
                            } header: {
                                Text("ShowRecorder Shows")
                            } footer: {
                                // The "not found" banner above has its own; one at a time (Eric, 2026-12-21).
                                if !notFoundShown { ShowRecorderButton(player: player) }
                            }
                        }
                        // The banner above offers the same button; one at a time, as with the footer. Back on Close.
                        if let missing = library.missingCopy, !offersOtherCopy {
                            OtherCopyFolderSection(library: library, missing: missing) { choose(.otherCopy) }
                        }
                    }
                    .refreshable { await library.reload() }
                } else if let name = library.unreachableFolder {
                    // A folder was chosen but can't be opened: a Drive unplugged or still mounting, or the folder moved or
                    // deleted. Say so, not the welcome (#209).
                    ScrollView { unreachable(name).frame(maxWidth: .infinity) }
                } else {
                    // The whole welcome when it fits; scrolling, not cut short, on a landscape iPhone (UX-38).
                    ViewThatFits(in: .vertical) {
                        welcome
                        ScrollView { welcome.frame(maxWidth: .infinity) }
                    }
                }
            }
            .navigationDestination(for: ShowRoute.self) { route in
                // By exact UTF-8 bytes, as `ShowLink.resolve` picked it: Swift's `==` would also match the name in the
                // other normalization form, which may be another folder.
                if let show = library.shows.first(where: { Array($0.name.utf8) == Array(route.name.utf8) }) {
                    TakesView(show: show, library: library, player: player, routing: routing)
                } else {
                    Text(ShowLinkWording.gone).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("SoundcheckPlayer")
            .toolbar {
                if library.hasFolder {
                    Button("Change folder") { choose(.main) }  // says what it does (UX-22)
                }
                Button { showingSettings = true } label: { Label("Settings", systemImage: "gearshape") }
                #if os(macOS)
                OutputMenu(outputs: player.outputs)
                #endif
            }
            .sheet(isPresented: $showingSettings) { SettingsSheet(routing: routing).showLinkMessageInSheet() }
            .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder]) { result in
                guard case .success(let url) = result else { return }
                switch choosingFor {
                case .otherCopy: library.chooseOther(url)
                case .main: chose(url)
                }
            }
            .folderPickerStart(choosingFor == .otherCopy ? .otherCopy : .folder, in: library)
            // On each list, with the Show link's message; the player screen has both in its alert slot (#36, #67).
            .safeAreaInset(edge: .top) {
                VStack(spacing: 8) {
                    ShowLinkMessageView(player: player)
                    RestoreBanner(routing: routing, player: player)
                }
                .padding(.horizontal)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 0) {
                    if let problem = library.problem { Text(problem).font(.footnote).foregroundStyle(.red).padding() }
                    MiniPlayerBar(player: player, routing: routing)
                }
            }
        }
        // The one switch question (#32), for Play on a player screen and on the mini player (#222).
        .modifier(StartDialog(flow: routing.flow))
        .id(stackID)
        .task { await library.reload() }
        .environment(openSheets)
        .environment(linkCenter)
        .onOpenURL { receive($0) }
        .task(id: linkSerial) { await handleLink() }
        .onChange(of: linkCenter.action) { _, action in
            guard let action else { return }
            linkCenter.action = nil
            switch action {
            case .showTakes(let show): openFromLink(show)
            case .changeFolder: choose(.main)
            case .chooseOtherCopy: choose(.otherCopy)
            }
        }
        .appearanceRoot()
    }

    /// A link that opened the app. With the link off in this build, coming to the front is all it does (decision 7).
    /// A newer link replaces the message the last one left, and a Show waiting for a folder.
    private func receive(_ url: URL) {
        guard ShowRecorderLinkAvailability.incomingOnInThisBuild else { return }
        let request = ShowLink.parse(url)
        guard request != .foreground else { return }
        linkCenter.clear()
        awaitingFolder = nil
        queue(request)
    }

    private func choose(_ folder: FolderChoice) {
        choosingFor = folder
        choosing = true
    }

    private func queue(_ request: ShowLinkRequest) {
        pendingLink = request
        linkSerial += 1
    }

    /// The main folder was chosen. A Show link waiting for a folder is asked again once it has been read. So is a link
    /// still being handled: its read may have begun before the folder was chosen and found none, and it would then
    /// wait for a folder already chosen (Reality Checker, #207). Asking it again stops that handling, and the new
    /// one's read begins after the folder was stored, so it sees it.
    private func chose(_ url: URL) {
        linkCenter.clear()
        library.choose(url)
        if let waiting = awaitingFolder ?? pendingLink {
            awaitingFolder = nil
            queue(waiting)
        }
    }

    /// Reads the folder again, read only, since ShowRecorder may have recorded the Show seconds ago, then does what
    /// `ShowLink.outcome` says. The reload returns only once a read begun after this call is on screen. A newer link
    /// takes over: this one then stops without a word, and leaves `pendingLink`, which is the newer one's, alone.
    /// While busy, a Show already listed is offered from the list as it is, without reading a Drive during playback.
    /// A link never plays, switches the Mixer or writes.
    private func handleLink() async {
        guard let request = pendingLink else { return }
        let serial = linkSerial
        var alreadyListed = false
        if case .show(let name) = request {
            alreadyListed = ShowLink.resolve(name: name, in: library.shows.map(\.name)) != nil
        }
        if !(isBusy && alreadyListed) {
            await library.reload()
        }
        // The task's cancellation may not have landed yet when a newer link came during the reload, so the serial is
        // checked too.
        guard serial == linkSerial, !Task.isCancelled else { return }
        pendingLink = nil
        let outcome = ShowLink.outcome(
            for: request, incomingOn: ShowRecorderLinkAvailability.incomingOnInThisBuild, hasFolder: library.hasFolder,
            listed: library.shows.map(\.name), missingCopy: library.missingCopy != nil,
            otherCopyChosen: library.otherFolderName != nil, isBusy: isBusy)
        switch outcome {
        case .nothing:
            break
        case .open(let show):
            openFromLink(show)
        case .waitingForFolder:
            awaitingFolder = request
            linkCenter.show(outcome, folderName: nil, missingDrive: false)
        case .malformedNote, .notFound, .offer:
            linkCenter.show(outcome, folderName: library.folderName, missingDrive: library.missingCopy == .drive)
        }
    }

    /// Opens a Show's Take list in place of whatever screen is on top, with its Takes read again. The Player lives here,
    /// above the stack, so audio goes on. When one Show or one Take was picked, its Takes are the first screen, so the
    /// stack goes back to it, and the folder is read again in case the offer came from a list that wasn't.
    private func openFromLink(_ show: String) {
        linkCenter.clear()
        if library.aloneTakes != nil {
            path = []
            Task { await library.reload() }
        } else {
            path = [ShowRoute(name: show)]
        }
        stackID += 1
    }

    /// Something a link must leave alone (decision 1): a Take or Stems loaded, even paused, or still loading; a start
    /// or Restore running; a sheet, picker or dialog open; or the player screen showing.
    private var isBusy: Bool {
        let starting = switch routing.flow.step {
        case .reading?, .asking?: true
        default: false
        }
        return player.takeFolder != nil || player.isStarting || starting || routing.isRestoring || showingSettings
            || choosing || openSheets.isAnyOpen
    }

    /// The first screen, before a folder is chosen: what the app does and where to start.
    private var welcome: some View {
        VStack(spacing: 16) {
            Image(systemName: "folder.badge.questionmark").font(.system(size: 48)).foregroundStyle(.tint)
            Text("Where are your Stems?").font(.title2.bold())
            Text("SoundcheckPlayer plays multitrack Stems back into your mixer over USB, for a virtual soundcheck.")
                .multilineTextAlignment(.center)
            Text("Choose the folder your DAW exported the Stems to, or a folder of such folders.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            Text(Self.showRecorderHint)
                .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
            Button("Choose folder") { choose(.main) }.buttonStyle(.borderedProminent)
            // After the button, so VoiceOver reads it right after "Choose folder".
            Text(Self.folderPickerHint)
                .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
            // Below the picker's hint, which stays right after "Choose folder" (Eric's review, 2026-12-20).
            ShowRecorderButton(player: player).font(.footnote)
        }
        .padding(24)
        .frame(maxWidth: 520)
    }

    /// The first screen when the chosen folder can't be reached (#209). Nothing watches for the Drive, so "Try again"
    /// reads the folder once more after it's plugged in.
    private func unreachable(_ name: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "folder.badge.questionmark").font(.system(size: 48)).foregroundStyle(.tint)
            Text("Can't reach \"\(name)\". If it's on a Drive, plug it in and try again, or choose a folder.")
                .multilineTextAlignment(.center)
            Button("Try again") { Task { await library.reload() } }.buttonStyle(.borderedProminent)
            Button("Choose folder") { choose(.main) }
        }
        .padding(24)
        .frame(maxWidth: 520)
    }

    /// How to use the folder picker on this platform.
    private static var folderPickerHint: String {
        #if os(macOS)
        return FolderPickerWording.hint(onMac: true)
        #else
        return FolderPickerWording.hint(onMac: false)
        #endif
    }

    /// Where ShowRecorder keeps its Shows on this platform. The words are `ShowLinkWording`'s, shared with a link's hint.
    private static var showRecorderHint: String {
        #if os(macOS)
        return ShowLinkWording.showRecorderHint(onMac: true, onPad: false)
        #else
        return ShowLinkWording.showRecorderHint(onMac: false, onPad: UIDevice.current.userInterfaceIdiom == .pad)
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
        let starter = TakeStarter(show: show, library: library, player: player, routing: routing)
        TakeList(show: show.name, takes: takes, player: player, routing: routing) { starter.play($0) }
        .task {
            let opened = await library.takes(of: show)
            opened.access?.end()  // only listing; playing opens the folder again and holds it
            takes = opened.takes
        }
    }
}

/// Starts a Take of `show` from the library's folder, for the Show's Take list and for the first screen when one Show
/// or one Take was picked (#143).
@MainActor
struct TakeStarter {
    let show: ShowSummary
    let library: ShowsLibrary
    let player: Player
    let routing: MixerRouting

    /// Plays through the start flow (#32): at once, or after asking to switch the Mixer's inputs.
    func play(_ take: ShowTake) {
        let stems = take.contents.stems.map(\.usbChannels)
        Task { await routing.flow.play(take.contents.folder, stems: stems, outputs: player.outputsBeforePlay()) { start(take) } }
    }

    private func start(_ take: ShowTake) {
        let (library, player, show) = (library, player, show)
        player.start {
            let opened = await library.takes(of: show)
            player.play(take, access: opened.access)
        }
    }
}

/// A Show's Takes, with the Restore banner on top and the mini player at the foot (#67).
struct TakeList: View {
    let show: String
    let takes: [ShowTake]
    let player: Player
    let routing: MixerRouting
    let play: (ShowTake) -> Void

    var body: some View {
        List {
            TakeRows(show: show, takes: takes, player: player, routing: routing, play: play)
        }
        .navigationTitle(show)
        .safeAreaInset(edge: .top) {
            VStack(spacing: 8) {
                ShowLinkMessageView(player: player)
                RestoreBanner(routing: routing, player: player)
            }
            .padding(.horizontal)
        }
        .safeAreaInset(edge: .bottom) { MiniPlayerBar(player: player, routing: routing) }
    }
}

/// A Show's Takes as rows, each opening the player screen (#25): in the Show's Take list, and on the first screen when
/// one Show or one Take was picked (#143).
struct TakeRows: View {
    let show: String
    let takes: [ShowTake]
    let player: Player
    let routing: MixerRouting
    let play: (ShowTake) -> Void

    var body: some View {
        ForEach(takes, id: \.contents.folder) { showTake in
            NavigationLink {
                PlayerScreen(content: PlayerContent(take: showTake, show: show), player: player, routing: routing) {
                    play(showTake)
                }
            } label: {
                TakeRow(take: showTake, isPlaying: player.takeFolder == showTake.contents.folder && player.isPlaying)
            }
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
                Text("\(contents.stems.count) Stems").font(.callout).secondaryText()
            }
            Text("\(seconds / 60):\(String(format: "%02d", seconds % 60)) · \(contents.metadata.startedAt.formatted(date: .abbreviated, time: .shortened)) · \(markers == 0 ? "No Markers" : markers == 1 ? "1 Marker" : "\(markers) Markers")")
                .font(.callout).secondaryText()
        }
        .padding(.vertical, 4)
    }
}

/// A folder of Stems from a DAW (#23), on the player screen (#25), with the mapping screen a tap away. The channels
/// come from the automatic rules and the operator's saved mapping.
struct StemFolderView: View {
    let folder: StemFolderSummary
    let library: ShowsLibrary
    let player: Player
    let routing: MixerRouting
    @State private var assignments: [ChannelAssignment] = []
    @State private var showingChannels = false

    var body: some View {
        PlayerScreen(content: content, player: player, routing: routing, start: { play() }, editChannels: { showingChannels = true })
            .sheet(isPresented: $showingChannels, onDismiss: { Task { assignments = await library.assignments(for: folder) } }) {
                ChannelMappingScreen(folder: folder, library: library, outputCount: player.snapshot.output?.channelCount,
                                     isLoaded: player.takeFolder == folder.folder)
                    .showLinkMessageInSheet()
            }
            .countsAsOpen(showingChannels)
            .task { assignments = await library.assignments(for: folder) }
    }

    private var content: PlayerContent {
        PlayerContent(title: folder.name, subtitle: "\(folder.files.count) Stems", folder: folder.folder,
                      stems: assignments.filter { !$0.channels.isEmpty }.map {
                          .init(name: StemDisplayName.name($0.file), usbChannels: $0.channels)
                      }, isFolder: true)
    }

    private func play() {
        guard !assignments.isEmpty else { return }
        Task { await routing.flow.play(folder.folder, stems: assignments.map(\.channels), outputs: player.outputsBeforePlay()) { start() } }
    }

    private func start() {
        let (folder, assignments, library, player) = (folder, assignments, library, player)
        player.start { player.play(folder, assignments: assignments, access: await library.openFolder()) }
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
            change.map(SwitchWording.question) ?? "",
            isPresented: Binding(get: { change != nil }, set: { if !$0 { flow.cancel() } }),
            titleVisibility: .visible
        ) {
            Button("Switch and play") { Task { await flow.switchAndPlay() } }
            Button("Play without switching") { flow.playWithoutSwitching() }
            Button("Cancel", role: .cancel) { flow.cancel() }
        } message: {
            Text(change.map(SwitchWording.detail) ?? "")
        }
    }
}

/// Offers to put the Mixer's inputs back while a switch is pending and nothing plays (#8): after playback, and at
/// launch after a crash.
struct RestoreBanner: View {
    let routing: MixerRouting
    let player: Player
    @Environment(\.appearanceMode) private var mode
    /// What a Restore pressed here put back, shown for a few seconds where the banner was (UX-09).
    @State private var restored: String?
    /// Asking whether to forget the switch, so a slip of the finger can't drop the only Restore (#165).
    @State private var isAskingToForget = false

    var body: some View {
        if routing.pending == nil, let restored {
            // A Restore that went through: say so where it was pressed, in the palette's info pair, then go.
            let tones = Tones(mode: mode)
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill").accessibilityHidden(true)
                Text(restored).font(.callout.weight(.medium))
                Spacer(minLength: 0)
            }
            .foregroundStyle(tones.text(.alertInfo))
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(tones.fill(.alertInfo), in: RoundedRectangle(cornerRadius: 10))
            .accessibilityElement(children: .combine)
            .task {
                try? await Task.sleep(for: .seconds(6))
                self.restored = nil
            }
        } else if let pending = routing.pending, !player.isPlaying {
            // Palette's warning pair (#67): solid fill and high-contrast text, readable in sunlight.
            let tones = Tones(mode: mode)
            let text = tones.text(.alertWarning)
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill").accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(MixerRouting.pendingLine(pending))
                        .font(.callout.weight(.medium))
                    if let problem = routing.restoreProblem {
                        Text(problem).font(.footnote)
                    }
                }
                Spacer(minLength: 4)
                Button {
                    Task {
                        await routing.restore()
                        // Only a Restore the Mixer confirmed clears the pending switch.
                        if routing.pending == nil, let message = routing.message {
                            restored = message
                            AccessibilityNotification.Announcement(message).post()
                        }
                    }
                } label: {
                    Group { if routing.isRestoring { ProgressView().controlSize(.small).tint(tones.fill(.alertWarning)) } else { Text("Restore") } }.frame(minHeight: 30)
                }
                #if os(macOS)
                // A bordered prominent button loses its tint on macOS while the window isn't active, which left
                // orange text on a pale button: this one keeps its colors.
                .buttonStyle(FilledBannerButtonStyle(fill: text, label: tones.fill(.alertWarning)))
                #else
                .buttonStyle(.borderedProminent)
                .tint(text)
                .foregroundStyle(tones.fill(.alertWarning))
                #endif
                .disabled(routing.isRestoring)
                Menu {
                    // Says that this sends nothing to the mixer, unlike Restore (UX-27).
                    Button("I put them back myself (send nothing)") { isAskingToForget = true }
                } label: { Image(systemName: "ellipsis.circle").tapTarget() }
                .accessibilityLabel("More")
            }
            .foregroundStyle(text)
            .padding(.horizontal, 12)
            .frame(minHeight: 56)
            .background(tones.fill(.alertWarning), in: RoundedRectangle(cornerRadius: 10))
            .confirmationDialog(SwitchWording.forgetQuestion, isPresented: $isAskingToForget, titleVisibility: .visible) {
                Button("Forget the switch", role: .destructive) { routing.forgetPending() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(SwitchWording.forgetDetail(pending))
            }
            .countsAsOpen(isAskingToForget)
        }
    }
}

/// The Mixer's address, with Find Mixers on the current network, as a sheet.
struct MixerView: View {
    let routing: MixerRouting
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            MixerForm(routing: routing)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .appearanceRoot()
    }
}

/// The Mixer's address and Find Mixers, in the Mixer sheet and Settings.
struct MixerForm: View {
    @Bindable var routing: MixerRouting

    var body: some View {
        Form { MixerAddressSections(routing: routing) }
            .formStyle(.grouped)
            .navigationTitle("Mixer")
    }
}

/// The Mixer's address and Find Mixers, as sections of a form.
struct MixerAddressSections: View {
    @Bindable var routing: MixerRouting
    /// For Find mixers' retry: the Local Network prompt makes the scene inactive (#216).
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
                Section(MixerRouting.addressHeading) {
                    // Says what goes here, with an example (UX-15).
                    TextField("Mixer's IP address", text: $routing.address, prompt: Text("Mixer's IP address, like 192.168.1.20"))
                        .autocorrectionDisabled()
                        #if os(iOS)
                        // An IP address: digits and dots, no capital (UX-17).
                        .keyboardType(.numbersAndPunctuation)
                        .textInputAutocapitalization(.never)
                        #endif
                    // It only fills in the address; it joins no network (UX-16).
                    Button("On the XR18's own Wi-Fi? Use \(MixerRouting.xr18WiFi)") { routing.address = MixerRouting.xr18WiFi }
                    Button(routing.isSearching ? "Finding mixers…" : "Find mixers") { Task { await routing.findMixers() } }
                        .disabled(routing.isSearching)
                        .onAppear { routing.front.update(isFront: scenePhase == .active) }
                        // A search waiting for the app to come back to the front ends without its retry.
                        .onDisappear { routing.front.cancelWaiting() }
                        .onChange(of: scenePhase) { _, phase in routing.front.update(isFront: phase == .active) }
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
}

#Preview {
    ContentView()
}
