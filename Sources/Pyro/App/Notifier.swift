import Foundation
import UserNotifications

enum Notifier {
    /// Posts a notification, asking for permission the first time one is needed.
    static func send(title: String, body: String) {
        // Notifications need a real app bundle; `swift run` has none.
        guard Bundle.main.bundleIdentifier != nil else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { allowed, _ in
            guard allowed else { return }
            center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
        }
    }
}
