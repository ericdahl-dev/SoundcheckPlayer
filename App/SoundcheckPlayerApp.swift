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
            // A Show link from ShowRecorder goes to the window that is open, never a second one with a second Player
            // (decision 8). File > New Window can still open one; that is its own issue.
            .handlesExternalEvents(preferring: ["*"], allowing: ["*"])
            // Tall enough for the player screen's meters under its header, Markers and transport: at the old 450 pt
            // default the meters had no height at all (UX-13). A smaller window saved before is grown to this.
            .frame(minWidth: 640, minHeight: 640)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 900, height: 760)
        // With no window open, a link opens this one.
        .handlesExternalEvents(matching: ["*"])
        #endif
    }
}
