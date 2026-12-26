import SwiftUI
import UserNotifications

@main
struct TickerBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var stockService: StockService
    @StateObject private var updateChecker = UpdateChecker()

    var body: some Scene {
        MenuBarExtra {
            WatchlistView(service: stockService, updateChecker: updateChecker)
        } label: {
            MenuBarLabel(service: stockService)
        }
        .menuBarExtraStyle(.window)
    }

    init() {
        // Create the service here and hand the same object to both the state and
        // the timers. With a default value on the property, the Xcode 27 SDK
        // creates a second instance, so the timers would refresh one service
        // while the views show the other.
        let service = StockService()
        _stockService = State(initialValue: service)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [service] in
            service.startTimers()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
    }

    // Show notifications even when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}
