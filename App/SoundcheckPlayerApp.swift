import SwiftUI

@main
struct SoundcheckPlayerApp: App {
    #if DEBUG && os(iOS)
    // SPIKE #143, never merge: a scene delegate that reads `openInPlace` for a shared folder.
    @UIApplicationDelegateAdaptor(FolderShareSpikeAppDelegate.self) private var folderShareSpikeDelegate
    #endif
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if DebugPreview.takeFolder != nil || DebugPreview.stemFolder != nil { DebugPreviewScreen() } else { ContentView().folderShareSpike() }
            #else
            ContentView()
            #endif
        }
    }
}
