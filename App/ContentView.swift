import SwiftUI

/// The first screen. For now it says what the app is for; picking a Show and playing a Take come with #3.
struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "waveform.badge.play")
                    .font(.system(size: 56))
                    .foregroundStyle(.tint)
                Text("Play a Take back into your mixer")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                Text("SoundcheckPlayer plays the Stems ShowRecorder recorded, each to its own USB return, so you can mix the band without the band.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: 520)
            .navigationTitle("SoundcheckPlayer")
        }
    }
}

#Preview {
    ContentView()
}
