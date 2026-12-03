/// The name of the Debug preview's silent fake interface (#25). Screenshots ask for a real interface's name with
/// `-previewInterfaceName`, so the header reads "X18/XR18 · 18 out · 48 kHz" (docs/app-store/listing.md, open
/// question 8). Only the Debug build makes a fake interface; a Release build never uses this.
public enum PreviewInterface {
    public static let silentName = "Preview interface (silent)"

    /// The name asked for, or the silent name when none (or a blank one) is.
    public static func name(asked: String?) -> String {
        guard let asked, !asked.allSatisfy(\.isWhitespace) else { return silentName }
        return asked
    }
}
