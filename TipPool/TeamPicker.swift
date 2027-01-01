import SwiftUI

/// The sheet for choosing who worked from the saved names.
struct TeamPicker: View {
    let model: TipPoolModel
    @Bindable var team: TeamStore

    @State private var chosen: Set<String> = []
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(team.members) { member in
                    row(member.name)
                        // Swipe left to delete a name.
                        .swipeActions {
                            Button("Delete", role: .destructive) { delete(member) }
                        }
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .overlay {
                if team.members.isEmpty {
                    ContentUnavailableView("No saved names", systemImage: "person.2")
                }
            }
            .navigationTitle("Who Worked?")
            .navigationBarTitleDisplayMode(.inline)
            .messageAlert($team.errorMessage)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(chosen.isEmpty ? "Add" : "Add \(chosen.count)", action: addChosen)
                        .disabled(chosen.isEmpty)
                }
            }
        }
    }

    private func row(_ name: String) -> some View {
        let isInShift = model.isInShift(name)
        let isChosen = chosen.contains(name)

        return Button {
            toggle(name)
        } label: {
            HStack(spacing: 14) {
                InitialBadge(name: name)
                Text(name)
                    .foregroundStyle(Theme.primaryText)
                Spacer(minLength: 0)

                if isInShift {
                    Text("Added")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                } else {
                    Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(isChosen ? Theme.primaryGreen : Theme.secondaryText)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isInShift)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private func toggle(_ name: String) {
        if chosen.contains(name) {
            chosen.remove(name)
        } else {
            chosen.insert(name)
        }
    }

    private func delete(_ member: TeamMember) {
        chosen.remove(member.name)
        team.delete(member)
    }

    private func addChosen() {
        // Keep the order of the list.
        model.addEmployees(named: team.members.map(\.name).filter(chosen.contains))
        dismiss()
    }
}
