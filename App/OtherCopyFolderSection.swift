import Destinations
import ShowTakes
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// The optional second folder, for the ShowRecorder Copy the chosen folder lacks (#46): on an iPhone, On My iPhone ›
/// ShowRecorder and the Drive are separate places. With both, a Take whose Copy has Gaps plays from the other Copy.
/// Shown only when the chosen folder holds one ShowRecorder Copy, never for a folder of Stems from a DAW.
struct OtherCopyFolderSection: View {
    let library: ShowsLibrary
    let missing: DestinationKind
    @State private var choosing = false

    var body: some View {
        Section {
            if let name = library.otherFolderName {
                LabeledContent("ShowRecorder's \(kind) folder", value: name)
                Button("Choose another") { choosing = true }
                Button("Stop using it", role: .destructive) { library.forgetOther() }
            } else {
                Button("Also use ShowRecorder's \(kind) folder") { choosing = true }
            }
        } footer: {
            Text(footer)
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result { library.chooseOther(url) }
        }
        .folderPickerStart(.otherCopy, in: library)
        .countsAsOpen(choosing)
    }

    private var kind: String { missing == .drive ? "Drive" : "Device" }

    /// The words are `OtherCopyFolderWording`'s, in the package, where a test reads them.
    private var footer: String {
        #if os(macOS)
        return OtherCopyFolderWording.footer(missing: missing, onMac: true, onPad: false)
        #else
        return OtherCopyFolderWording.footer(missing: missing, onMac: false, onPad: UIDevice.current.userInterfaceIdiom == .pad)
        #endif
    }
}
