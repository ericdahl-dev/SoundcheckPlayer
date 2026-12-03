#if os(macOS)
import SwiftUI

/// The toolbar menu that picks the Mac's output (#10): every output device with its output count, the chosen one
/// checked. A change applies the next time something plays.
struct OutputMenu: View {
    let outputs: MacOutputs

    var body: some View {
        Menu {
            if outputs.connected.isEmpty {
                Text("No output devices")
            }
            ForEach(outputs.connected, id: \.uid) { output in
                Toggle(isOn: Binding(get: { outputs.chosen == output }, set: { if $0 { outputs.choose(output) } })) {
                    Text("\(output.name) (\(output.outputs) output\(output.outputs == 1 ? "" : "s"))")
                }
            }
        } label: {
            Label("Output: \(outputs.chosen?.name ?? "None")", systemImage: "speaker.wave.2")
                .labelStyle(.titleAndIcon)
        }
        .help("The interface to play to. A change applies the next time you play.")
    }
}
#endif
