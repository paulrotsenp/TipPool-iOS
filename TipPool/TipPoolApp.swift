import SwiftUI

@main
struct TipPoolApp: App {
    @AppStorage("appearance") private var appearance = Appearance.system
    @State private var reminders = ReminderStore()

    var body: some Scene {
        WindowGroup {
            ContentView(reminders: reminders)
                .preferredColorScheme(appearance.colorScheme)
        }
    }
}
