import Observation
import UserNotifications

/// Saves the reminder and plans its notifications on the phone. Nothing goes through a server.
@Observable
final class ReminderStore: NSObject, UNUserNotificationCenterDelegate {
    private(set) var reminder: Reminder

    /// True when notifications for TipSera are turned off in the iPhone's settings.
    private(set) var isBlocked = false

    /// Goes up when someone taps a reminder, so the app can open My Tips.
    private(set) var tapCount = 0

    private var loggedDays: Set<Day> = []
    private var planning: Task<Void, Never>?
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
        let previous = planning
        previous?.cancel()

        // One at a time, because the iPhone removes and adds notifications in the background.
        planning = Task { @MainActor in
            await previous?.value
            await plan()
        }
    }

    @MainActor
    private func plan() async {
        let old = await center.pendingNotificationRequests().map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: old)

        for shift in reminder.nextShifts(after: Date(), skipping: loggedDays) where !Task.isCancelled {
            let content = UNMutableNotificationContent()
            content.title = "Log your tips"
            content.body = "How much did you take home? Add it to My Tips."
            content.sound = .default

            // A new identifier each time, so removing the old plan can't touch this one.
            do { try await center.add(UNNotificationRequest(
                identifier: UUID().uuidString,
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: reminder.time(for: shift), repeats: false)
            ))
            } catch { debug("add failed \(error)") }
        }

        if !Task.isCancelled {
            let list = await center.pendingNotificationRequests()
            let first = list.compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }.sorted().prefix(2)
            debug("on \(reminder.isOn) minutes \(reminder.minutes) old \(old.count) pending \(list.count) first \(Array(first))")
            try? await Task.sleep(for: .seconds(2))
            let later = await center.pendingNotificationRequests()
            debug("2s later pending \(later.count) cancelled \(Task.isCancelled)")
        }
        isBlocked = await center.notificationSettings().authorizationStatus == .denied
    }

    private func debug(_ text: String) {
        guard let path = ProcessInfo.processInfo.environment["DUMP"] else { return }
        let old = (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
        try? (old + "\(Date()) \(text)\n").write(toFile: path, atomically: true, encoding: .utf8)
    }

    // MARK: - Called by the iPhone

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        DispatchQueue.main.async {
            self.tapCount += 1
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
