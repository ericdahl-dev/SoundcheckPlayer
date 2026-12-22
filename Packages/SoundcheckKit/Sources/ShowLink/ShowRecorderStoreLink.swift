/// The fixed values for the "Open ShowRecorder" and "Get ShowRecorder" button (the SR <-> SP cross-link). Plain
/// strings, so they are tested here and read by the app, which is the only place that touches StoreKit or the system.
public enum ShowRecorderStoreLink {
    /// ShowRecorder's App Store ID, for `SKStoreProductParameterITunesItemIdentifier`.
    public static let itunesItemIdentifier = "6820213310"
    /// `SKStoreProductParameterCampaignToken`: App Store Connect counts the visit as SoundcheckPlayer's.
    public static let campaignToken = "sp-app"
    /// `SKStoreProductParameterProviderToken`: the developer's App Store Connect provider ID.
    public static let providerToken = "117729664"

    /// ShowRecorder's URL scheme. iOS only: it asks whether ShowRecorder is installed, and opens it, with no path and
    /// no parameters. It is also in `LSApplicationQueriesSchemes`. The Mac doesn't use it (decision 9).
    public static let urlScheme = "showrecorder"
    public static let openURLString = "\(urlScheme)://"

    /// ShowRecorder's bundle identifier, for the Mac's lookup of the installed app.
    public static let bundleIdentifier = "dev.ericdahl.ShowRecorder"
}
