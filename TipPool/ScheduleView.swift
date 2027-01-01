import SwiftUI

/// One week of planned shifts.
struct ScheduleView: View {
    @Bindable var schedule: ScheduleStore
    let team: TeamStore

    @State private var week = ShiftDay.working().week
    @State private var editedShift: PlannedShift?
    @State private var newShiftDay: NewShiftDay?

    private struct NewShiftDay: Identifiable {
        let day: ShiftDay
        var id: ShiftDay { day }
    }

    private var hasShifts: Bool {
        week.contains { !schedule.shifts(on: $0).isEmpty }
    }

    var body: some View {
        List {
            weekPicker
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            ForEach(week, id: \.self) { day in
                Section(day.longText) {
                    ForEach(schedule.shifts(on: day)) { shift in
                        Button { editedShift = shift } label: { row(shift) }
                            .buttonStyle(.plain)
                            // Swipe left to delete a shift.
                            .swipeActions {
                                Button("Delete", role: .destructive) { schedule.delete(shift) }
                            }
                    }

                    Button { newShiftDay = NewShiftDay(day: day) } label: {
                        Label("Add shift", systemImage: "plus.circle")
                    }
                    .accessibilityLabel("Add shift on \(day.longText)")
                }
                .listRowBackground(Theme.card)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Schedule")
        .navigationBarTitleDisplayMode(.inline)
        .solidTitleBar()
        .toolbar {
            ScreenTitle("Schedule")
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: schedule.message(for: week))
                    .disabled(!hasShifts)
            }
        }
        .messageAlert($schedule.errorMessage)
        .sheet(item: $editedShift) { ShiftEditor(schedule: schedule, team: team, shift: $0) }
        .sheet(item: $newShiftDay) { ShiftEditor(schedule: schedule, team: team, day: $0.day) }
    }

    private var weekPicker: some View {
        HStack {
            weekButton("chevron.left", label: "Previous week", days: -7)
            Spacer()
            Text("\(week[0].shortText) – \(week[6].shortText)")
                .font(.headline)
                .foregroundStyle(Theme.primaryText)
            Spacer()
            weekButton("chevron.right", label: "Next week", days: 7)
        }
    }

    private func weekButton(_ icon: String, label: String, days: Int) -> some View {
        Button {
            week = week.map { $0.adding(days: days) }
        } label: {
            Image(systemName: icon)
                .font(.headline)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(label)
    }

    private func row(_ shift: PlannedShift) -> some View {
        HStack(spacing: 14) {
            InitialBadge(name: shift.name)
            VStack(alignment: .leading, spacing: 2) {
                Text(shift.name)
                    .foregroundStyle(Theme.primaryText)
                Text(shift.timeText)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// The sheet for adding shifts, or changing one.
private struct ShiftEditor: View {
    let schedule: ScheduleStore
    let team: TeamStore
    let original: PlannedShift?

    @State private var chosen: Set<String> = []
    @State private var newName = ""
    @State private var day: Date
    @State private var start: ShiftTime?
    @State private var end: ShiftTime?
    @State private var errorMessage: String?
    @Environment(\.dismiss) private var dismiss

    init(schedule: ScheduleStore, team: TeamStore, day: ShiftDay) {
        self.schedule = schedule
        self.team = team
        original = nil
        _day = State(initialValue: day.date)
    }

    init(schedule: ScheduleStore, team: TeamStore, shift: PlannedShift) {
        self.schedule = schedule
        self.team = team
        original = shift
        _day = State(initialValue: shift.day.date)
        _start = State(initialValue: shift.start)
        _end = State(initialValue: shift.end)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("When") {
                    DatePicker("Day", selection: $day, displayedComponents: .date)
                    TimeBox(title: "Start", time: start, suggestion: ShiftTime(hour: 16)) { start = $0 }
                    TimeBox(title: "End", time: end, suggestion: ShiftTime(hour: 22), emptyText: "Close") { end = $0 }
                    if end != nil {
                        Button("Works until closing") { end = nil }
                    }
                }
                .listRowBackground(Theme.card)

                if original == nil {
                    people
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(original?.name ?? "Add Shift")
            .navigationBarTitleDisplayMode(.inline)
            .messageAlert($errorMessage)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
            }
        }
    }

    private var people: some View {
        Section("Who") {
            TextField("New name", text: $newName)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .onChange(of: newName) { _, typed in newName = InputParser.nameOnly(typed) }

            ForEach(team.members) { member in
                let isChosen = chosen.contains(member.name)

                Button {
                    if isChosen { chosen.remove(member.name) } else { chosen.insert(member.name) }
                } label: {
                    HStack {
                        Text(member.name)
                            .foregroundStyle(Theme.primaryText)
                        Spacer(minLength: 0)
                        Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundStyle(isChosen ? Theme.primaryGreen : Theme.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .listRowBackground(Theme.card)
    }

    /// The chosen people, and the typed name when it isn't one of them.
    private var names: [String] {
        if let original { return [original.name] }

        var names = team.members.map(\.name).filter(chosen.contains)
        let typed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !typed.isEmpty && !names.contains(where: { $0.lowercased() == typed.lowercased() }) {
            names.append(typed)
        }
        return names
    }

    private func save() {
        let day = ShiftDay(date: day)

        guard let start else {
            errorMessage = "Choose when the shift starts."
            return
        }
        guard !names.isEmpty else {
            errorMessage = "Choose who works this shift."
            return
        }
        guard start != end else {
            errorMessage = "The shift starts and ends at the same time."
            return
        }

        let busy = names.filter { schedule.hasShift($0, on: day, except: original?.id) }
        guard busy.isEmpty else {
            errorMessage = "Already working on \(day.longText): \(busy.joined(separator: ", ")). Change that shift instead."
            return
        }

        schedule.save(names.map { PlannedShift(id: original?.id ?? UUID(), name: $0, day: day, start: start, end: end) })
        if original == nil {
            team.add(newName)
        }
        dismiss()
    }
}
