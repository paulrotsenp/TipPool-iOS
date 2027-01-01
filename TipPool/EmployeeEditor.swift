import SwiftUI

/// The sheet for typing one employee's name, tips and working time.
/// Nothing changes on the main screen until Save is tapped.
struct EmployeeEditor: View {
    let model: TipPoolModel
    let team: TeamStore
    let original: EmployeeEntry

    @State private var entry: EmployeeEntry
    @State private var errorMessage: String?
    @FocusState private var isTyping: Bool
    @Environment(\.dismiss) private var dismiss

    init(model: TipPoolModel, team: TeamStore, entry: EmployeeEntry) {
        self.model = model
        self.team = team
        original = entry
        _entry = State(initialValue: entry)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    label("Employee Name")
                    input("Enter employee name", label: "Employee Name", text: $entry.name)
                        .textContentType(.name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .onChange(of: entry.name) { _, newName in
                            entry.name = InputParser.nameOnly(newName)
                        }
                    if !suggestedNames.isEmpty {
                        nameButtons
                    }

                    if !roleChoices.isEmpty {
                        label("Gets")
                        SettingsMenu(
                            title: "Gets",
                            choices: [nil] + roleChoices.map { Optional($0) },
                            label: { id in model.tipOutRole(id).map { "Tip out: \($0.name)" } ?? "A share by hours" },
                            selection: $entry.tipOutRoleID
                        )
                    }

                    if model.tipMode == .individual {
                        label("Tips Collected")
                        input("0.00", label: "Tips Collected", text: $entry.tips)
                            .keyboardType(.decimalPad)
                    }

                    label("Shift Start")
                    TimeBox(title: "Shift Start", time: startTime, suggestion: ShiftTime(hour: 16), onPick: pickStart)
                    Text(startHint)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)

                    label("Shift End")
                    EndTimeButtons(time: entry.endTime, onPick: pickEnd)

                    label("Working Time")
                    HStack(spacing: 12) {
                        input("Hours", label: "Hours", text: typedHours)
                            .keyboardType(.numberPad)
                        input("Minutes", label: "Minutes", text: typedMinutes)
                            .keyboardType(.numberPad)
                    }

                    Button("Save", action: save)
                        .buttonStyle(.filledAction)
                        .padding(.top, 20)
                }
                .padding(20)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(isNew ? "Add Employee" : "Edit Employee")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                // The number keypads have no return key.
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isTyping = false }
                }
            }
        }
        .interactiveDismissDisabled(entry != original)
        .messageAlert($errorMessage)
    }

    private var isNew: Bool {
        !model.employees.contains { $0.id == original.id }
    }

    // MARK: - Saved names

    /// Saved names that fit what was typed so far, without people already in the shift.
    private var suggestedNames: [String] {
        let typed = entry.name.trimmingCharacters(in: .whitespaces).lowercased()

        return team.members.map(\.name).filter { name in
            name.lowercased() != typed
                && (typed.isEmpty || name.lowercased().hasPrefix(typed))
                && !model.isInShift(name)
        }
    }

    private var nameButtons: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(suggestedNames, id: \.self) { name in
                    Button(name) {
                        choose(name)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.darkGreen)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Theme.lightGreen, in: Capsule())
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func choose(_ name: String) {
        isTyping = false
        entry.name = name
        entry.tipOutRoleID = team.members.first { $0.name == name }?.tipOutRoleID
    }

    // MARK: - Tip out

    /// The roles that are on tonight, and the one this person already has.
    private var roleChoices: [UUID] {
        model.tipOutRoles.filter { $0.isOn || $0.id == entry.tipOutRoleID }.map(\.id)
    }

    // MARK: - Working time

    private var startTime: ShiftTime? {
        entry.startTime ?? model.shiftStart
    }

    private var startHint: String {
        guard let shiftStart = model.shiftStart else {
            return "This counts for everyone. You can change it for one person later."
        }
        if let ownStart = entry.startTime, ownStart != shiftStart {
            return "Only for this person. Everyone else started at \(shiftStart.text)."
        }
        return "The same for everyone. A change here is only for this person."
    }

    private func pickStart(_ time: ShiftTime) {
        isTyping = false
        entry.startTime = time
        entry.fillHours(shiftStart: model.shiftStart)
    }

    private func pickEnd(_ time: ShiftTime) {
        isTyping = false
        entry.endTime = time
        entry.fillHours(shiftStart: model.shiftStart)
    }

    private var typedHours: Binding<String> {
        Binding(get: { entry.hours }, set: { entry.typeHours($0) })
    }

    private var typedMinutes: Binding<String> {
        Binding(get: { entry.minutes }, set: { entry.typeMinutes($0) })
    }

    private func save() {
        isTyping = false

        do {
            try model.check(entry)
            model.save(entry)
            team.add(entry.name, tipOutRoleID: entry.tipOutRoleID)
            dismiss()
        } catch {
            errorMessage = model.message(for: error)
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.bold())
            .foregroundStyle(Theme.primaryText)
            .padding(.top, 8)
            .accessibilityHidden(true)
    }

    // VoiceOver reads the label aloud, because the hint disappears once text is typed.
    private func input(_ hint: String, label: String, text: Binding<String>) -> some View {
        TextField(label, text: text, prompt: Text(hint).foregroundStyle(Theme.secondaryText))
            .focused($isTyping)
            .accessibilityLabel(label)
            .inputBox()
    }
}
