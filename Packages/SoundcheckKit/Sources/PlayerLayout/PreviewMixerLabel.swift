/// What the Mixer chip says in a Debug screenshot. A mixer simulator on the Mac answers at 127.0.0.1;
/// `-previewMixerLabel 192.168.1.20` shows a LAN address there instead, as the other App Store frames do
/// (docs/app-store/screenshots). Only a Debug build asks; a Release build shows the address.
public enum PreviewMixerLabel {
    /// The label asked for, or the address; nil when no Mixer is set up.
    public static func label(address: String, asked: String?) -> String? {
        guard !address.isEmpty else { return nil }
        guard let asked, !asked.allSatisfy(\.isWhitespace) else { return address }
        return asked
    }
}
