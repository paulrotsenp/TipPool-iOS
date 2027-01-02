import Observation
import UserNotifications

/// Saves the reminder and plans its notifications on the phone. Nothing goes through a server.
@Observable
final class ReminderStore: NSObject, UNUserNotificationCenterDelegate {
    private(set) var reminder: Reminder

    /// True when notifications for TipSera are turned off in the iPhone's settings.
    private(set) var isBlocked = false

    /// Set when someone taps a reminder, so the app can open My Tips.
    var wasTapped = false

    private var loggedDays: Set<Day> = []
    private let file: JSONFile<Reminder>
    private let center = UNUserNotificationCenter.current()

    init(fileURL: URL = URL.documentsDirectory.appending(path: "reminder.json")) {
        file = JSONFile(url: fileURL)
        reminder = file.load() ?? Reminder()
        super.init()
        center.delegate = self
    }

    func save(_ newReminder: Reminder) {
        let isTurnedOn = newReminder.isOn && !reminder.isOn
        reminder = newReminder
        try? file.save(newReminder)

        // The iPhone asks for permission only the first time.
        if isTurnedOn {
            center.requestAuthorization(options: [.alert, .sound]) { _, _ in
                DispatchQueue.main.async { self.refresh() }
            }
        } else {
            refresh()
        }
    }

    /// Days that are in My Tips don't need a reminder.
    func skip(_ days: Set<Day>) {
        loggedDays = days
        refresh()
    }

    /// Plans the next reminders again. An iPhone keeps at most 64, so this runs each time the app opens.
    func refresh() {
        center.removeAllPendingNotificationRequests()

        for shift in reminder.nextShifts(after: Date(), skipping: loggedDays) {
            let content = UNMutableNotificationContent()
            content.title = "Log your tips"
            content.body = "How much did you take home? Add it to My Tips."
            content.sound = .default

            center.add(UNNotificationRequest(
                identifier: "tips-\(shift.year)-\(shift.month)-\(shift.day)",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: reminder.time(for: shift), repeats: false)
            ))
        }

        if let path = ProcessInfo.processInfo.environment["DUMP"] {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [center] in
                center.getPendingNotificationRequests { list in
                    let first = list.compactMap { $0.trigger as? UNCalendarNotificationTrigger }.compactMap { $0.nextTriggerDate() }.sorted().prefix(3)
                    center.getNotificationSettings { s in
                        let text = "\(Date()) pending \(list.count) first \(Array(first)) auth \(s.authorizationStatus.rawValue) alert \(s.alertSetting.rawValue) zone \(TimeZone.current.identifier)\n"
                        let old = (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
                        try? (old + text).write(toFile: path, atomically: true, encoding: .utf8)
                    }
                }
            }
        }
        center.getNotificationSettings { settings in
            DispatchQueue.main.async { self.isBlocked = settings.authorizationStatus == .denied }
        }
    }

    // MARK: - Called by the iPhone

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        DispatchQueue.main.async {
            self.wasTapped = true
            completionHandler()
        }
    }

    /// Shows the reminder even while the app is open.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
