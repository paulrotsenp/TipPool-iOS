import SwiftUI

/// The screen for the roles and the way tips are split.
struct RulesView: View {
    @Bindable var store: RulesStore

    @State private var editedRole: Role?

    private var rules: SplitRules { store.rules }

    var body: some View {
        List {
            Section {
                Picker("Split by", selection: Binding(get: { rules.method }, set: store.setMethod)) {
                    ForEach(SplitMethod.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .disabled(rules.roles.isEmpty)
            } header: {
                Text("Split by")
            } footer: {
                Text(rules.roles.isEmpty ? "Add your roles first. Then you can split by points or percentages." : rules.method.explanation)
            }
            .listRowBackground(Theme.card)

            Section {
                ForEach(rules.roles) { role in
                    Button { editedRole = role } label: { row(role) }
                        .buttonStyle(.plain)
                        // Swipe left to delete a role.
                        .swipeActions {
                            Button("Delete", role: .destructive) { store.deleteRole(role) }
                        }
                }

                Button { editedRole = Role() } label: {
                    Label("Add role", systemImage: "plus.circle")
                }
            } header: {
                Text("Roles")
            } footer: {
                if rules.method == .percentages && rules.totalPercent != 100 {
                    Text("The percentages add up to \(rules.totalPercent)%. They must add up to 100%.")
                        .foregroundStyle(Theme.deleteRed)
                } else {
                    Text("Give each person their role when you add them to a shift. TipSera remembers it.")
                }
            }
            .listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Split Rules")
        .navigationBarTitleDisplayMode(.inline)
        .solidTitleBar()
        .toolbar { ScreenTitle("Split Rules") }
        .messageAlert($store.errorMessage)
        .sheet(item: $editedRole) { RoleEditor(store: store, role: $0) }
    }

    private func row(_ role: Role) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(role.name)
                    .foregroundStyle(Theme.primaryText)
                if role.isManager {
                    Text("Manager")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            Spacer(minLength: 8)

            switch rules.method {
            case .hours: EmptyView()
            case .points: Text("\(role.points) points")
            case .percentages: Text("\(role.percent)%")
            }
        }
        .foregroundStyle(Theme.secondaryText)
        .contentShape(Rectangle())
    }
}

private struct RoleEditor: View {
    let store: RulesStore

    @State var role: Role
    @State private var errorMessage: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Role name") {
                    TextField("Like Server or Busser", text: $role.name)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Role name")
                }
                .listRowBackground(Theme.card)

                Section {
                    Picker("Points per hour", selection: $role.points) {
                        ForEach(0...100, id: \.self) { Text("\($0)") }
                    }
                    Picker("Part of the pool", selection: $role.percent) {
                        ForEach(0...100, id: \.self) { Text("\($0)%") }
                    }
                } footer: {
                    Text("Points count when you split by points. The part of the pool counts when you split by percentages.")
                }
                .pickerStyle(.navigationLink)
                .listRowBackground(Theme.card)

                Section {
                    Toggle("Manager or supervisor", isOn: $role.isManager)
                        .tint(Theme.selectedGreen)
                } footer: {
                    Text("In the US, managers and supervisors can't take money from a tip pool. TipSera asks before it pays one.")
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Role")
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

    private func save() {
        let name = role.name.trimmingCharacters(in: .whitespacesAndNewlines)

        if name.isEmpty {
            errorMessage = "Type a name for the role."
        } else if store.isNameTaken(name, by: role) {
            errorMessage = "You already have a role named \(name)."
        } else {
            role.name = name
            store.saveRole(role)
            dismiss()
        }
    }
}
