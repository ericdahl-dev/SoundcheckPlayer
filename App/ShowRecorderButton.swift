import Availability
import ShowLink
import SwiftUI
#if os(iOS)
import StoreKit
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// "Open ShowRecorder" when it is installed, "Get ShowRecorder" when it isn't (the SR <-> SP cross-link). Which one,
/// or neither, is `ShowRecorderLinkAvailability`'s call. It is off while a Take plays, with the reason under it
/// (decision 2): ShowRecorder in front could interrupt the soundcheck's audio. It sends nothing (decision 4): Apple's
/// store sheet makes its own requests, and the campaign token is how App Store Connect counts the visit.
struct ShowRecorderButton: View {
    let player: Player
    @State private var installed = ShowRecorderApp.isInstalled
    @State private var showingStore = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let control = ShowRecorderLinkAvailability.decide(
            installed: installed,
            openOn: ShowRecorderLinkAvailability.openOnInThisBuild,
            storeOn: ShowRecorderLinkAvailability.storeOnInThisBuild)
        VStack(spacing: 4) {
            switch control {
            case .open:
                Button(ShowLinkWording.openShowRecorder) { ShowRecorderApp.open() }
                    .disabled(player.isPlaying)
            case .get:
                #if os(iOS)
                Button(ShowLinkWording.getShowRecorder) { showingStore = true }
                    .disabled(player.isPlaying)
                #else
                // The Mac has no in-app product page; "Get" is hidden there (decision 6).
                EmptyView()
                #endif
            case .hidden:
                EmptyView()
            }
            if control != .hidden, player.isPlaying {
                Text(ShowLinkWording.notWhilePlaying).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.borderless)
        .onAppear { installed = ShowRecorderApp.isInstalled }
        // It may have been installed or deleted while SoundcheckPlayer was in the background.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { installed = ShowRecorderApp.isInstalled }
        }
        #if os(iOS)
        .sheet(isPresented: $showingStore) { ShowRecorderStoreSheet(close: { showingStore = false }).ignoresSafeArea() }
        .countsAsOpen(showingStore)
        #endif
    }
}

/// What the system says about ShowRecorder. Not checked on a device, a Simulator or a Mac yet.
@MainActor
enum ShowRecorderApp {
    static var isInstalled: Bool {
        #if os(iOS)
        // Needs `showrecorder` in LSApplicationQueriesSchemes. False until a ShowRecorder that declares it is installed.
        guard let url = URL(string: ShowRecorderStoreLink.openURLString) else { return false }
        return UIApplication.shared.canOpenURL(url)
        #elseif os(macOS)
        // By bundle identifier, not a URL (decision 9). Unverified under the App Sandbox: if Launch Services answers nil
        // for a sandboxed app, the button stays hidden.
        return appURL != nil
        #else
        return false
        #endif
    }

    static func open() {
        #if os(iOS)
        guard let url = URL(string: ShowRecorderStoreLink.openURLString) else { return }
        UIApplication.shared.open(url)
        #elseif os(macOS)
        guard let url = appURL else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        #endif
    }

    #if os(macOS)
    private static var appURL: URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: ShowRecorderStoreLink.bundleIdentifier)
    }
    #endif
}

#if os(iOS)
/// ShowRecorder's App Store page in Apple's own sheet, so SoundcheckPlayer stays open underneath. If the page can't load
/// the sheet closes.
private struct ShowRecorderStoreSheet: UIViewControllerRepresentable {
    let close: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(close: close) }

    func makeUIViewController(context: Context) -> SKStoreProductViewController {
        let controller = SKStoreProductViewController()
        controller.delegate = context.coordinator
        let parameters: [String: Any] = [
            SKStoreProductParameterITunesItemIdentifier: ShowRecorderStoreLink.itunesItemIdentifier,
            SKStoreProductParameterCampaignToken: ShowRecorderStoreLink.campaignToken,
            SKStoreProductParameterProviderToken: ShowRecorderStoreLink.providerToken,
        ]
        let close = context.coordinator.close
        Task {
            do { try await controller.loadProduct(withParameters: parameters) } catch { close() }
        }
        return controller
    }

    func updateUIViewController(_ controller: SKStoreProductViewController, context: Context) {}

    final class Coordinator: NSObject, SKStoreProductViewControllerDelegate {
        let close: () -> Void
        init(close: @escaping () -> Void) { self.close = close }

        func productViewControllerDidFinish(_ controller: SKStoreProductViewController) { close() }
    }
}
#endif
