import StemFolder
import SwiftUI

/// The mapping screen (#23): every file in a folder of Stems with the channels it plays on, to pick or clear, with
/// nothing plugged in. Each change is saved at once, in the app and in the folder's `SoundcheckPlayer.json` (ADR 0001).
struct ChannelMappingScreen: View {
    let folder: StemFolderSummary
    let library: ShowsLibrary
    /// The open interface's outputs; nil with none, so only channels past 32 are flagged.
    let outputCount: Int?
    /// True while this folder is the loaded item (playing, paused or finished): it keeps the mapping it was loaded
    /// with until another Take or folder is played, so the screen says so (#129).
    let isLoaded: Bool
    @State private var mapping: StemMapping?
    @State private var channelCounts: [String: Int] = [:]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let mapping {
                    let collisions = ChannelEditing.collisions(mapping.assignments)
                    let conflicts = ChannelWording.conflicts(collisions: collisions, channelsPastOutputs: mapping.channelsPastOutputs,
                                                             outputCount: outputCount)
                    if !conflicts.isEmpty {
                        Section("Before Play") {
                            ForEach(conflicts, id: \.self) { Text($0).foregroundStyle(.orange) }
                        }
                    }
                    Section {
                        ForEach(mapping.assignments, id: \.file) { assignment in
                            row(assignment, in: mapping,
                                flagged: Set(collisions.keys).union(mapping.channelsPastOutputs))
                        }
                        #if os(macOS)
                        // macOS draws a List section footer on one line, so the note is a row there (#232).
                        guessNote.font(.footnote).foregroundStyle(.secondary)
                        #endif
                    } header: {
                        if isLoaded { Text("This folder keeps its old channels until you play another Take or folder.").textCase(nil) }
                    } footer: {
                        #if !os(macOS)
                        guessNote
                        #endif
                    }
                    Section {
                        Button("Reset to automatic") { change { await library.resetToAutomatic(folder) } }
                    }
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("Edit channels")
            .toolbar { Button("Done") { dismiss() } }
            .task { await reload() }
        }
        .macListSheetSize()
    }

    private var guessNote: some View {
        // How the first guess was made, so a file on another number than its own isn't a surprise (UX-25).
        Text("A file numbered 5 plays on channel 5, a stereo file on two side by side. When the numbers are "
             + "track numbers, the files go in order from channel 1. Tap a file to change its channels. "
             + (outputCount.map { "Checked against the interface's \($0) outputs." }
                ?? "No interface needed: pick channels 1 to \(ChannelRules.defaultChannelLimit) now, and plug in at the gig."))
    }

    private func row(_ assignment: ChannelAssignment, in mapping: StemMapping, flagged: Set<Int>) -> some View {
        let choices = ChannelEditing.choices(for: assignment.file, channelCount: channelCounts[assignment.file] ?? 1,
                                             in: mapping.assignments)
        return Menu {
            // The file's channels now carry a checkmark (UX-26).
            Button { pick([], for: assignment.file) } label: { menuLabel("Don't play", current: assignment.channels.isEmpty) }
            ForEach(choices, id: \.channels) { choice in
                Button { pick(choice.channels, for: assignment.file) } label: {
                    menuLabel(ChannelWording.choice(choice), current: choice.channels == assignment.channels)
                }
            }
        } label: {
            HStack {
                Text(assignment.channels.isEmpty ? "–" : assignment.channels.map(String.init).joined(separator: "-"))
                    .monospacedDigit().frame(minWidth: 44, alignment: .leading)
                    .foregroundStyle(flagged.isDisjoint(with: assignment.channels) ? Color.primary : Color.orange)
                VStack(alignment: .leading) {
                    Text(assignment.file).foregroundStyle(.primary)
                    if let why = ChannelWording.note(assignment) {
                        Text(why).font(.footnote).foregroundStyle(.orange)
                    }
                }
            }
        }
        .accessibilityLabel("\(assignment.file), \(ChannelWording.spoken(assignment.channels))")
    }

    @ViewBuilder private func menuLabel(_ text: String, current: Bool) -> some View {
        if current { Label(text, systemImage: "checkmark") } else { Text(text) }
    }

    private func pick(_ channels: [Int], for file: String) {
        change { await library.save(channels: channels, for: file, in: folder) }
    }

    private func change(_ save: @escaping () async -> Void) {
        Task {
            await save()
            await reload()
        }
    }

    private func reload() async {
        let loaded = await library.mapping(for: folder, outputCount: outputCount)
        mapping = loaded.mapping
        channelCounts = loaded.channelCounts
    }
}
