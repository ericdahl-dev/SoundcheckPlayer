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
/// or neither, is `ShowRecorderLinkAvailability`'s call. It is off while a Take plays, with "Pause to open ShowRecorder"
/// under it (decision 2): ShowRecorder in front could interrupt the soundcheck's audio. It sends nothing (decision 4):
/// Apple's store page makes its own requests, and the campaign token is how App Store Connect counts the visit.
struct ShowRecorderButton: View {
    let player: Player
    /// The most lines each note under the button takes; nil wraps them in full. A Show link's banner on a landscape
    /// iPhone sets 1, so a "not found" note with this button stays within the screen's height.
    var noteLines: Int?
    @State private var installed = ShowRecorderApp.isInstalled
    /// The App Store page couldn't load: say so under the button until the next tap.
    @State private var storeFailed = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(OpenSheets.self) private var sheets: OpenSheets?

    var body: some View {
        let control = ShowRecorderLinkAvailability.decide(
            installed: installed,
            openOn: ShowRecorderLinkAvailability.openOnInThisBuild,
            storeOn: ShowRecorderLinkAvailability.storeOnInThisBuild)
        VStack(alignment: .leading, spacing: 4) {
            switch control {
            case .open:
                Button { ShowRecorderApp.open() } label: { Text(ShowLinkWording.openShowRecorder).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true).tapTarget() }
                    .disabled(player.isPlaying)
                    // In a Show link's banner its text size is capped, so a long press shows it larger.
                    .accessibilityShowsLargeContentViewer()
            case .get:
                #if os(iOS)
                Button {
                    storeFailed = false
                    ShowRecorderStorePage.present(sheets: sheets, failed: { storeFailed = true })
                } label: {
                    Text(ShowLinkWording.getShowRecorder).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true).tapTarget()
                }
                .disabled(player.isPlaying)
                .accessibilityShowsLargeContentViewer()
                #else
                // The Mac has no in-app product page; "Get" is hidden there (decision 6).
                EmptyView()
                #endif
            case .hidden:
                EmptyView()
            }
            if control != .hidden, player.isPlaying {
                // Not dimmed: only the buttons are disabled while a Take plays, and the note says why.
                Text(ShowLinkWording.pauseToOpen).font(.footnote)
                    .lineLimit(noteLines)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if control == .get, storeFailed {
                // Primary, with a warning icon, so it reads as a problem; wrapped, never cut to one line.
                Label {
                    Text(ShowLinkWording.storeFailed).multilineTextAlignment(.leading)
                        .lineLimit(noteLines)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
                .font(.footnote)
                .foregroundStyle(.primary)
            }
        }
        .buttonStyle(.borderless)
        .onAppear { installed = ShowRecorderApp.isInstalled }
        // It may have been installed or deleted while SoundcheckPlayer was in the background.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { installed = ShowRecorderApp.isInstalled }
        }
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
/// ShowRecorder's App Store page, in Apple's own `SKStoreProductViewController`, which Apple says can't be embedded.
/// So it is loaded first, then presented modally from the top view controller of the active window, never as a
/// SwiftUI sheet's view, and dismissed from `productViewControllerDidFinish`. From the tap until it is dismissed it
/// counts as an open sheet, so a Show link never moves the screen under it (Reality Checker, #208). If the page can't
/// load, `failed` says so; there is no web fallback (ob2, 2026-12-20).
@MainActor
enum ShowRecorderStorePage {
    /// One ID in `OpenSheets` for the page, whichever button opened it.
    private static let openID = UUID()
    /// Counts taps, so a load that finishes after a newer tap is dropped.
    private static var request = 0
    /// The page's delegate, held while the page is up: the controller keeps only a weak reference.
    private static var delegate: Delegate?
    /// Watches for the page being swiped away, which may not call `productViewControllerDidFinish`.
    private static var swipeWatcher: SwipeWatcher?

    static func present(sheets: OpenSheets?, failed: @escaping @MainActor () -> Void) {
        request += 1
        let mine = request
        sheets?.set(openID, open: true)
        let controller = SKStoreProductViewController()
        let delegate = Delegate { sheets?.set(Self.openID, open: false) }
        Self.delegate = delegate
        controller.delegate = delegate
        let parameters: [String: Any] = [
            SKStoreProductParameterITunesItemIdentifier: ShowRecorderStoreLink.itunesItemIdentifier,
            SKStoreProductParameterCampaignToken: ShowRecorderStoreLink.campaignToken,
            SKStoreProductParameterProviderToken: ShowRecorderStoreLink.providerToken,
        ]
        Task {
            var loaded = true
            do { try await controller.loadProduct(withParameters: parameters) } catch { loaded = false }
            // A newer tap took over: this load is dropped, and the newer one holds the open state.
            guard mine == Self.request else { return }
            // The operator left the app while it loaded, or there is nothing to present from: drop it.
            guard loaded, UIApplication.shared.applicationState == .active, let top = Self.topViewController() else {
                sheets?.set(Self.openID, open: false)
                Self.delegate = nil
                if !loaded { failed() }
                return
            }
            let watcher = SwipeWatcher { sheets?.set(Self.openID, open: false); Self.delegate = nil }
            Self.swipeWatcher = watcher
            top.present(controller, animated: true) {
                // UIKit can refuse to present (the top controller is already presenting, or is being dismissed),
                // and then no delegate call ever comes: clear the open state here, or a Show link sees "busy" for good.
                if controller.presentingViewController == nil { Self.notPresented(sheets: sheets, request: mine) }
            }
            // Checked right away too: a refused present may never run its completion.
            guard controller.presentingViewController != nil else {
                Self.notPresented(sheets: sheets, request: mine)
                return
            }
            controller.presentationController?.delegate = watcher
        }
    }

    /// The page never came up: nothing is open, so nothing is held. Only for the newest tap, whose state this is.
    private static func notPresented(sheets: OpenSheets?, request mine: Int) {
        guard mine == request else { return }
        sheets?.set(openID, open: false)
        delegate = nil
        swipeWatcher = nil
    }

    /// Clears the open state when the page is swiped down, so a later Show link isn't treated as busy for good.
    private final class SwipeWatcher: NSObject, UIAdaptivePresentationControllerDelegate {
        let dismissed: @MainActor () -> Void
        init(dismissed: @escaping @MainActor () -> Void) { self.dismissed = dismissed }

        func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
            dismissed()
            ShowRecorderStorePage.swipeWatcher = nil
        }
    }

    /// The view controller on top in the active window scene: a SwiftUI sheet's, when one is up.
    private static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed { top = presented }
        return top
    }

    final class Delegate: NSObject, SKStoreProductViewControllerDelegate {
        let finished: @MainActor () -> Void
        init(finished: @escaping @MainActor () -> Void) { self.finished = finished }

        func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) {
            // StoreKit calls this on the main thread, but the protocol isn't marked so; only the closure is sent over.
            let finished = finished
            MainActor.assumeIsolated {
                viewController.dismiss(animated: true)
                finished()
                ShowRecorderStorePage.delegate = nil
            }
        }
    }
}
#endif
