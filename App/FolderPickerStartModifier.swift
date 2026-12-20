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
    /// Where each picker starts, worked out ahead. One picker serves both folders, and the list sets which one in the
    /// same moment it opens the picker, too soon for a start worked out then: so both are ready, and `picker` only
    /// picks one (Reality Checker, #207).
    @State private var starts: [FolderPickerStart.Picker: URL] = [:]

    func body(content: Content) -> some View {
        content
            // Nil, the value until a folder is remembered and found, leaves the picker to the system.
            .fileDialogDefaultDirectory(starts[picker])
            // Every choice ends in a reload, so the starts are worked out again whenever the remembered folders change.
            .task(id: library.isLoading) {
                guard !library.isLoading else { return }
                var found: [FolderPickerStart.Picker: URL] = [:]
                for each in [FolderPickerStart.Picker.folder, .otherCopy] {
                    found[each] = await library.pickerStart(for: each)
                }
                starts = found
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
