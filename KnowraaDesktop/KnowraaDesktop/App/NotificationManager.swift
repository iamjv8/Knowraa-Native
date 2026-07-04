import UserNotifications

struct NotificationManager {
    static let shared = NotificationManager()

    private init() {}

    func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    func notifyIndexed(filename: String) {
        let content = UNMutableNotificationContent()
        content.title = "Knowraa"
        content.body = "\(filename) is ready to search."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }
}
