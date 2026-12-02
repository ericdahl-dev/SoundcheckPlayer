import Shows
import SwiftUI
import UniformTypeIdentifiers

/// Pick the Shows folder, a Show and a Take, and play it into the mixer (#3).
struct ContentView: View {
    @State private var library = ShowsLibrary()
    @State private var player = Player()
    @State private var choosingFolder = false

    var body: some View {
        NavigationStack {
            Group {
                if library.hasFolder {
                    List {
                        if library.shows.isEmpty, !library.isLoading {
                            Text("No ShowRecorder Shows in \(library.folderName ?? "this folder").").foregroundStyle(.secondary)
                        }
                        ForEach(library.shows) { show in
                            NavigationLink(show.name) { TakesView(show: show, library: library, player: player) }
                        }
                    }
                    .refreshable { await library.reload() }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "folder.badge.questionmark").font(.system(size: 48)).foregroundStyle(.tint)
                        Text("Where are your Shows?").font(.title2.bold())
                        Text("Choose On My iPhone › ShowRecorder for the Shows on this iPhone, or the Drive folder ShowRecorder records to.")
                            .multilineTextAlignment(.center).foregroundStyle(.secondary)
                        Button("Choose Shows folder") { choosingFolder = true }.buttonStyle(.borderedProminent)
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
            }
            .fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) { result in
                if case .success(let url) = result { library.choose(url) }
            }
            .task { await library.reload() }
            .safeAreaInset(edge: .bottom) {
                if let problem = library.problem { Text(problem).font(.footnote).foregroundStyle(.red).padding() }
            }
        }
    }
}

/// A Show's Takes, each with Play and Pause.
struct TakesView: View {
    let show: ShowSummary
    let library: ShowsLibrary
    let player: Player
    @State private var takes: [TakeContents] = []

    var body: some View {
        List {
            ForEach(takes, id: \.folder) { take in
                let current = player.takeFolder == take.folder
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Take \(take.metadata.take)").font(.headline)
                        Text("\(take.stems.count) Stems").foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            if current { player.togglePause() } else { play(take) }
                        } label: {
                            Image(systemName: current && player.isPlaying ? "pause.fill" : "play.fill").font(.title2)
                        }
                        .buttonStyle(.borderless)
                    }
                    if current {
                        Text(String(format: "%d:%02d", Int(player.seconds) / 60, Int(player.seconds) % 60)).monospacedDigit()
                    }
                    if current || player.takeFolder == nil, let status = player.status {
                        Text(status).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(show.name)
        .task {
            let opened = await library.takes(of: show)
            opened.access?.end()  // only listing; playing opens the folder again and holds it
            takes = opened.takes
        }
        .onDisappear { player.stop() }
    }

    private func play(_ take: TakeContents) {
        Task {
            let opened = await library.takes(of: show)
            player.play(take, access: opened.access)
        }
    }
}

#Preview {
    ContentView()
}
