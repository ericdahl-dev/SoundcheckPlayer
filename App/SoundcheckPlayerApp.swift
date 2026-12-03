import SwiftUI

@main
struct SoundcheckPlayerApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if DebugPreview.takeFolder != nil { DebugPreviewScreen() } else { ContentView() }
            #else
            ContentView()
            #endif
        }
    }
}
