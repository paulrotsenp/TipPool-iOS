import SwiftUI

/// The sheet for typing one employee's name, tips and working time.
/// Nothing changes on the main screen until Save is tapped.
struct EmployeeEditor: View {
    let model: TipPoolModel
    let original: EmployeeEntry

    @State private var entry: EmployeeEntry
    @State private var errorMessage: String?
    @FocusState private var isTyping: Bool
    @Environment(\.dismiss) private var dismiss

    init(model: TipPoolModel, entry: EmployeeEntry) {
        self.model = model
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

                    if model.tipMode == .individual {
                        label("Tips Collected")
                        input("0.00", label: "Tips Collected", text: $entry.tips)
                            .keyboardType(.decimalPad)
                    }

                    label("Working Time")
                    HStack(spacing: 12) {
                        input("Hours", label: "Hours", text: $entry.hours)
                            .keyboardType(.numberPad)
                        input("Minutes", label: "Minutes", text: $entry.minutes)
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

    private func save() {
        isTyping = false

        do {
            try model.check(entry)
            model.save(entry)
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
