import SwiftUI

@main
struct TipPoolApp: App {
    @AppStorage("appearance") private var appearance = Appearance.system
    private let reminders = ReminderStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView(reminders: reminders)
                .preferredColorScheme(appearance.colorScheme)
        }
    }
}
