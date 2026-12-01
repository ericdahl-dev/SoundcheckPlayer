import SwiftUI

struct ContentView: View {
    @State private var tones = ToneEngine()
    @State private var soloText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Interface") {
                    Text(tones.report).font(.footnote.monospaced())
                    Button("Read the interface again") { tones.prepare() }
                }
                Section("Test pattern") {
                    Text("Output n plays n beeps, then a pause. On the XR18, set channels 1-16 and Aux to their USB return and watch the meters.")
                        .font(.footnote)
                    TextField("Play one output alone (blank = all)", text: $soloText)
                        .keyboardType(.numberPad)
                        .onChange(of: soloText) { tones.solo = Int(soloText) }
                    Button(tones.isPlaying ? "Stop" : "Play") { tones.isPlaying ? tones.stop() : tones.play() }
                        .font(.headline)
                }
            }
            .navigationTitle("XR18 Out")
            .onAppear { tones.prepare() }
        }
    }
}
