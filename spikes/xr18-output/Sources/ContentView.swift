import SwiftUI

struct ContentView: View {
    @State private var tones = ToneEngine()
    @State private var soloText = ""
    @State private var mixer = MixerUSB()

    var body: some View {
        NavigationStack {
            Form {
                Section("Interface") {
                    Text(tones.report).font(.footnote.monospaced())
                    Button("Read the interface again") { tones.prepare() }
                }
                Section("XR18 inputs") {
                    Text("Switches channels 1-16 and Aux to their USB return, over the mixer's network. Restore puts back what was there.")
                        .font(.footnote)
                    Picker("Network", selection: $mixer.host) {
                        Text("XR18 Wi-Fi").tag("192.168.1.1")
                        Text("Home (.146)").tag("192.168.1.146")
                    }
                    .pickerStyle(.segmented)
                    TextField("XR18 address", text: $mixer.host)
                        .keyboardType(.numbersAndPunctuation)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button("All inputs to USB") { Task { await mixer.allToUSB() } }
                        .disabled(mixer.busy)
                    Button("Restore inputs") { Task { await mixer.restore() } }
                        .disabled(mixer.busy || mixer.saved == nil)
                    Button("Read the switches") { Task { await mixer.readOnly() } }
                        .disabled(mixer.busy)
                    Text(mixer.status).font(.footnote.monospaced())
                }
                Section("Test pattern") {
                    Text("Output n plays n beeps, then a pause. On the XR18, set channels 1-16 and Aux to their USB return and watch the meters.")
                        .font(.footnote)
                    Picker("Channel layout", selection: $tones.layout) {
                        ForEach(ToneEngine.Layout.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .disabled(tones.isPlaying)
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
