import Foundation
import Sparkle

/// In-app updates through Sparkle. They are off unless Info.plist names an
/// update feed (`SUFeedURL`, with its `SUPublicEDKey`). This fork has none: the
/// original project's feed would replace the fork with the original app.
@MainActor
final class UpdateChecker: ObservableObject {
    private let updaterController: SPUStandardUpdaterController?

    init() {
        guard Self.hasFeed else {
            updaterController = nil
            return
        }
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
    }

    static var hasFeed: Bool {
        Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") != nil
    }

    var isAvailable: Bool { updaterController != nil }

    func checkForUpdates() {
        updaterController?.updater.checkForUpdates()
    }

    var canCheckForUpdates: Bool {
        updaterController?.updater.canCheckForUpdates ?? false
    }

    var automaticallyChecksForUpdates: Bool {
        get { updaterController?.updater.automaticallyChecksForUpdates ?? false }
        set { updaterController?.updater.automaticallyChecksForUpdates = newValue }
    }
}
