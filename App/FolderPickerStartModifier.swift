import Destinations
import Foundation
import StemFolder
import SwiftUI

extension View {
    /// Starts this view's folder picker where `FolderPickerStart` says (#143): in or next to the remembered folder.
    /// Put it right after the `fileImporter` it is for. Apple's page for `fileDialogDefaultDirectory` gives no rule
    /// for where it goes; the file dialog modifiers are written after the dialog in Apple's examples.
    func folderPickerStart(_ picker: FolderPickerStart.Picker, in library: ShowsLibrary) -> some View {
        modifier(FolderPickerStartModifier(picker: picker, library: library))
    }
}

private struct FolderPickerStartModifier: ViewModifier {
    let picker: FolderPickerStart.Picker
    let library: ShowsLibrary
    @State private var start: URL?

    func body(content: Content) -> some View {
        content
            // Nil, the value until a folder is remembered and found, leaves the picker to the system.
            .fileDialogDefaultDirectory(start)
            // Every choice ends in a reload, so the start is worked out again whenever the remembered folders change.
            .task(id: library.isLoading) {
                guard !library.isLoading else { return }
                start = await library.pickerStart(for: picker)
            }
    }
}

extension ShowsLibrary {
    /// Where `picker` starts. A remembered folder that can't be found now (no bookmark, one that doesn't resolve, a
    /// Drive that is unplugged) counts as none. Read on a thread of its own: a slow volume can take a while to answer.
    func pickerStart(for picker: FolderPickerStart.Picker) async -> URL? {
        let (store, otherStore) = (store, otherStore)
        let (folder, other): (URL?, URL?) = await DriveFolderStore.onOwnThread {
            (Self.rememberedFolder(in: store), picker == .otherCopy ? Self.rememberedFolder(in: otherStore) : nil)
        }
        #if os(macOS)
        return FolderPickerStart.url(for: picker, folder: folder, otherCopy: other, onMac: true)
        #else
        return FolderPickerStart.url(for: picker, folder: folder, otherCopy: other, onMac: false)
        #endif
    }

    private nonisolated static func rememberedFolder(in store: DriveFolderStore) -> URL? {
        guard case .available(let drive) = store.status() else { return nil }
        return drive.folder
    }
}
