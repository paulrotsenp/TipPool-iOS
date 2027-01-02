import SwiftUI

/// Turns the reminder on and chooses its time and days.
struct ReminderView: View {
    let store: ReminderStore

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        List {
            Section {
                Toggle("Remind me to log my tips", isOn: change(\.isOn))
                    .tint(Theme.selectedGreen)

                if store.reminder.isOn {
                    DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                }
            } footer: {
                Text("Days that are already in My Tips are skipped.")
            }
            .listRowBackground(Theme.card)

            if store.reminder.isOn {
                if store.isBlocked {
                    blockedSection
                }
                daysSection
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Reminder")
        .navigationBarTitleDisplayMode(.inline)
        .solidTitleBar()
        .toolbar { ScreenTitle("Reminder") }
        // A tapped reminder goes back to My Tips.
        .onChange(of: store.tapCount) { dismiss() }
    }

    private var blockedSection: some View {
        Section {
            Text("Notifications are off for TipSera, so the reminder can't show up.")
            Button("Open iPhone Settings") {
                if let settings = URL(string: UIApplication.openNotificationSettingsURLString) {
                    openURL(settings)
                }
            }
        }
        .listRowBackground(Theme.card)
    }

    private var daysSection: some View {
        Section {
            let columns = Array(
                repeating: GridItem(.flexible(), spacing: 6),
                count: textSize.isAccessibilitySize ? 2 : 7
            )

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(weekdays, id: \.self, content: dayButton)
            }
            .padding(.vertical, 6)
        } header: {
            Text("Days you work")
        } footer: {
            if store.reminder.isAfterMidnight {
                Text("This time is after midnight, so the reminder for a Friday shift comes early on Saturday.")
            }
        }
        .listRowBackground(Theme.card)
    }

    private func dayButton(_ weekday: Int) -> some View {
        let isChosen = store.reminder.weekdays.contains(weekday)
        let shape = RoundedRectangle(cornerRadius: 12)

        return Button {
            var reminder = store.reminder
            reminder.toggle(weekday)
            store.save(reminder)
        } label: {
            Text(Calendar.current.shortWeekdaySymbols[weekday - 1])
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(isChosen ? .white : Theme.primaryText)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isChosen ? Theme.selectedGreen : Theme.background, in: shape)
                .overlay(shape.stroke(Theme.border, lineWidth: isChosen ? 0 : 1))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Calendar.current.weekdaySymbols[weekday - 1])
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    /// Starts with Sunday or Monday, like the phone's own calendar.
    private var weekdays: [Int] {
        (0..<7).map { (Calendar.current.firstWeekday - 1 + $0) % 7 + 1 }
    }

    private var time: Binding<Date> {
        Binding(
            get: { ShiftTime(hour: store.reminder.minutes / 60, minute: store.reminder.minutes % 60).date },
            set: { change(\.minutes).wrappedValue = ShiftTime(date: $0).minutes }
        )
    }

    private func change<Value>(_ part: WritableKeyPath<Reminder, Value>) -> Binding<Value> {
        Binding(
            get: { store.reminder[keyPath: part] },
            set: { newValue in
                var reminder = store.reminder
                reminder[keyPath: part] = newValue
                store.save(reminder)
            }
        )
    }
}
