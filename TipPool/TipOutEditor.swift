import SwiftUI

/// The sheet for choosing what bussers, the bartender and others get before the split.
/// Nothing changes on the main screen until Save is tapped.
struct TipOutEditor: View {
    let model: TipPoolModel
    let store: TipOutStore

    /// One role with the number as it was typed.
    private struct Draft: Identifiable, Equatable {
        var role: TipOutRole
        var text: String

        var id: UUID { role.id }
    }

    @State private var drafts: [Draft]
    @State private var newName = ""
    @State private var errorMessage: String?
    @FocusState private var isTyping: Bool
    @Environment(\.dismiss) private var dismiss

    private let original: [Draft]

    init(model: TipPoolModel, store: TipOutStore) {
        self.model = model
        self.store = store
        original = store.roles.map { role in
            Draft(role: role, text: role.value == 0 ? "" : InputParser.text(fromHundredths: role.value))
        }
        _drafts = State(initialValue: original)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach($drafts) { $draft in
                        row($draft)
                    }
                    .onDelete { drafts.remove(atOffsets: $0) }

                    HStack {
                        TextField("Add another role", text: $newName)
                            .textInputAutocapitalization(.words)
                            .focused($isTyping)
                            .onSubmit(addRole)
                        Button("Add", action: addRole)
                            .buttonStyle(.borderless)
                            .disabled(trimmedName.isEmpty)
                    }
                } footer: {
                    Text("Turn on who gets a tip out tonight. Percentages are of the total tips. The rest is split by hours. Swipe left to delete a role.")
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Tip Out")
            .navigationBarTitleDisplayMode(.inline)
            .messageAlert($errorMessage)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
                // The number keypads have no return key.
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isTyping = false }
                }
            }
        }
        .interactiveDismissDisabled(drafts != original)
    }

    private func row(_ draft: Binding<Draft>) -> some View {
        let role = draft.wrappedValue.role

        return VStack(alignment: .leading, spacing: 12) {
            Toggle(role.name, isOn: draft.role.isOn)
                .font(.headline)
                .tint(Theme.selectedGreen)

            if role.isOn {
                HStack(spacing: 12) {
                    Picker("Percentage or amount", selection: draft.role.kind) {
                        Text("%").tag(TipOutKind.percent)
                        Text(model.currency.symbol).tag(TipOutKind.amount)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 110)

                    TextField(role.kind == .percent ? "Percentage" : "Amount", text: draft.text, prompt: Text("0"))
                        .keyboardType(.decimalPad)
                        .focused($isTyping)
                        .accessibilityLabel(role.kind == .percent ? "\(role.name) percentage" : "\(role.name) amount")
                        .inputBox()

                    if role.kind == .percent, let amount = amount(of: draft.wrappedValue) {
                        Text(amount)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    /// What a percentage comes to tonight. Nil until both numbers are typed.
    private func amount(of draft: Draft) -> String? {
        guard let role = try? readRole(draft), let total = try? model.totalCents() else { return nil }
        return model.money(role.cents(from: total))
    }

    private var trimmedName: String {
        newName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func addRole() {
        guard !trimmedName.isEmpty else { return }

        if drafts.contains(where: { $0.role.name.lowercased() == trimmedName.lowercased() }) {
            errorMessage = "\(trimmedName) is already in the list."
            return
        }

        drafts.append(Draft(role: TipOutRole(name: trimmedName, isOn: true), text: ""))
        newName = ""
    }

    /// Turns the typed number into the value of the role.
    private func readRole(_ draft: Draft) throws -> TipOutRole {
        var role = draft.role
        let isBlank = draft.text.trimmingCharacters(in: .whitespaces).isEmpty

        if isBlank {
            if role.isOn { throw TipError.missingTipOut(name: role.name) }
            role.value = 0
            return role
        }

        role.value = try InputParser.cents(from: draft.text)
        if role.kind == .percent && role.value > 10_000 {
            throw TipError.tipOutPercent(name: role.name)
        }
        return role
    }

    private func save() {
        isTyping = false

        do {
            store.save(try drafts.map(readRole))
            dismiss()
        } catch {
            errorMessage = model.message(for: error)
        }
    }
}
