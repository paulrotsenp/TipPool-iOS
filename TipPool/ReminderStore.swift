import Observation
import UserNotifications
import UIKit

func debugLog(_ text: String) {
    guard let path = ProcessInfo.processInfo.environment["DUMP"] else { return }
    let old = (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
    try? (old + "\(Date()) \(text)\n").write(toFile: path, atomically: true, encoding: .utf8)
}

/// Saves the reminder and plans its notifications on the phone. Nothing goes through a server.
@Observable
final class ReminderStore: NSObject, UNUserNotificationCenterDelegate {
    /// Only one, because the iPhone tells a single object about tapped reminders.
    static let shared = ReminderStore()

    private(set) var reminder: Reminder

    /// True when notifications for TipSera are turned off in the iPhone's settings.
    private(set) var isBlocked = false

    /// True after someone taps a reminder, until the app has opened My Tips.
    var wasTapped = false

    private var loggedDays: Set<Day> = []
    private var planning: Task<Void, Never>?
    private let file: JSONFile<Reminder>
    private let center = UNUserNotificationCenter.current()

    private init(fileURL: URL = URL.documentsDirectory.appending(path: "reminder.json")) {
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
            if !Task.isCancelled {
                let first = { await self.center.pendingNotificationRequests().compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }.sorted() }
                let now = await first()
                debugLog("plan on \(reminder.isOn) minutes \(reminder.minutes) pending \(now.count) first \(now.first?.description ?? "-")")
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(2))
                    let later = await first()
                    debugLog("  2s later pending \(later.count) first \(later.first?.description ?? "-")")
                }
            }
        }
    }

    @MainActor
    private func plan() async {
        let status = await center.notificationSettings().authorizationStatus
        isBlocked = status == .denied
        guard status == .authorized else { return }

        let wanted = Dictionary(
            uniqueKeysWithValues: reminder.nextShifts(after: Date(), skipping: loggedDays).map { shift in
                (identifier(of: shift), shift)
            }
        )

        // The iPhone can lose a notification that is added while it still removes others.
        // So wait for the old ones to go, and check the list again after adding.
        for _ in 0..<5 where !Task.isCancelled {
            let planned = await plannedIdentifiers()
            let old = planned.subtracting(wanted.keys)
            let missing = wanted.filter { !planned.contains($0.key) }
            if old.isEmpty && missing.isEmpty { return }

            if !old.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: Array(old))
                await waitUntilRemoved(old)
            }
            for (identifier, shift) in missing where !Task.isCancelled {
                try? await center.add(request(identifier, for: shift))
            }
        }
    }

    private func plannedIdentifiers() async -> Set<String> {
        Set(await center.pendingNotificationRequests().map(\.identifier))
    }

    private func waitUntilRemoved(_ old: Set<String>) async {
        for _ in 0..<40 {
            if await plannedIdentifiers().isDisjoint(with: old) { return }
            try? await Task.sleep(for: .milliseconds(50))
        }
    }

    /// Includes the time, so a reminder that didn't change can stay.
    private func identifier(of shift: Day) -> String {
        "tips-\(shift.year)-\(shift.month)-\(shift.day)-at-\(reminder.minutes)"
    }

    private func request(_ identifier: String, for shift: Day) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "Log your tips"
        content.body = "How much did you take home? Add it to My Tips."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: reminder.time(for: shift), repeats: false)
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }

    // MARK: - Called by the iPhone

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        DispatchQueue.main.async {
            self.wasTapped = true
            debugLog("didReceive state \(UIApplication.shared.applicationState.rawValue)")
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
