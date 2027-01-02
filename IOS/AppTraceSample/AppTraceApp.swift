import SwiftUI
import AppTrace

@main
struct AppTraceApp: App {
    init() {
        AppTrace.start()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    print("[Deeplink] \(url.absoluteString)")
                    NotificationCenter.default.post(
                        name: .appTraceDeeplink,
                        object: url
                    )
                }
        }
    }
}

extension Notification.Name {
    static let appTraceDeeplink = Notification.Name("AppTraceDeeplink")
}
