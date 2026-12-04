import SwiftUI

@main
struct SoundcheckPlayerApp: App {
    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                if DebugPreview.takeFolder != nil || DebugPreview.stemFolder != nil { DebugPreviewScreen() } else { ContentView() }
                #else
                ContentView()
                #endif
            }
            #if os(macOS)
            // Tall enough for the player screen's meters under its header, Markers and transport: at the old 450 pt
            // default the meters had no height at all (UX-13). A smaller window saved before is grown to this.
            .frame(minWidth: 640, minHeight: 640)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 900, height: 760)
        #endif
    }
}
