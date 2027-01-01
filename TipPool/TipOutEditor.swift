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
    @State private var foodSales: String
    @State private var liquorSales: String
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
        _foodSales = State(initialValue: model.foodSales)
        _liquorSales = State(initialValue: model.liquorSales)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Tonight's sales") {
                    salesRow("Food sales", text: $foodSales)
                    salesRow("Liquor sales", text: $liquorSales)
                }
                .listRowBackground(Theme.card)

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
                    Text("Turn on who gets a tip out tonight. It comes out of the tips, and the rest is split by hours. If two people share a role, add both as employees and TipSera splits it by their hours. Swipe left to delete a role.")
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
        .interactiveDismissDisabled(drafts != original || foodSales != model.foodSales || liquorSales != model.liquorSales)
    }

    private func row(_ draft: Binding<Draft>) -> some View {
        let role = draft.wrappedValue.role

        return VStack(alignment: .leading, spacing: 12) {
            Toggle(role.name, isOn: draft.role.isOn)
                .font(.headline)
                .tint(Theme.selectedGreen)

            if role.isOn {
                HStack(spacing: 12) {
                    TextField(role.name, text: draft.text, prompt: Text("0"))
                        .keyboardType(.decimalPad)
                        .focused($isTyping)
                        .accessibilityLabel(role.kind == .amount ? "\(role.name) amount" : "\(role.name) percentage")
                        .inputBox()
                        .frame(minWidth: 70)

                    SettingsMenu(
                        title: "\(role.name) is based on",
                        choices: TipOutKind.allCases,
                        label: \.label,
                        selection: draft.role.kind
                    )
                    .layoutPriority(1)
                }

                if role.kind != .amount, let amount = amountText(of: draft.wrappedValue) {
                    Text("\(role.name) get\(role.name.hasSuffix("s") ? "" : "s") \(amount)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func salesRow(_ title: String, text: Binding<String>) -> some View {
        HStack {
            Text(title)
                .accessibilityHidden(true)
            TextField(title, text: text, prompt: Text("0.00"))
                .accessibilityLabel(title)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .focused($isTyping)
        }
    }

    /// Nil while the box is blank or not a valid amount.
    private func sales(_ text: String) -> Int? {
        try? InputParser.cents(from: text)
    }

    /// What a percentage comes to tonight. Nil until the numbers it needs are typed.
    private func amountText(of draft: Draft) -> String? {
        let tips = try? model.totalCents()
        if draft.role.kind == .tips && tips == nil { return nil }

        let amounts = ShiftAmounts(tips: tips ?? 0, foodSales: sales(foodSales), liquorSales: sales(liquorSales))
        guard let cents = try? readRole(draft).cents(from: amounts) else { return nil }
        return model.money(cents)
    }

    /// Blank sales are fine until a role needs them.
    private func checkSales() throws {
        for text in [foodSales, liquorSales] where !text.trimmingCharacters(in: .whitespaces).isEmpty {
            _ = try InputParser.cents(from: text)
        }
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

        drafts.append(Draft(role: TipOutRole(name: trimmedName, kind: .allSales, isOn: true), text: ""))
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
        if role.kind != .amount && role.value > 10_000 {
            throw TipError.tipOutPercent(name: role.name)
        }
        return role
    }

    private func save() {
        isTyping = false

        do {
            let roles = try drafts.map(readRole)
            try checkSales()
            store.save(roles)
            model.setSales(food: foodSales, liquor: liquorSales)
            dismiss()
        } catch {
            errorMessage = model.message(for: error)
        }
    }
}
