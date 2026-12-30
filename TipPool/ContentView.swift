import SwiftUI

/// The main screen: the total, the employees and the Calculate button.
struct ContentView: View {
    @State private var model = TipPoolModel()
    @State private var store = SavedSplitStore()
    @State private var editedEmployee: EmployeeEntry?
    @State private var employeeToRemove: EmployeeEntry?
    @State private var shownResult: TipDistribution?
    @State private var savedResult: TipDistribution?
    @State private var isShowingHistory = false
    @State private var isAskingToClear = false
    @FocusState private var isTyping: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    TotalTipsCard(model: model, isTyping: $isTyping)
                    TipModePicker(selected: model.tipMode) { mode in
                        isTyping = false
                        model.setTipMode(mode)
                    }
                    employeeList
                    calculateButton
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .top, spacing: 0) {
                // Keeps scrolled content from showing behind the clock and battery.
                Color.clear
                    .frame(height: 0)
                    .background(Theme.background)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                // The number keypads have no return key.
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isTyping = false }
                }
            }
            .navigationDestination(item: $shownResult) { result in
                TipBreakdownView(
                    result: result,
                    isSaved: isSaved(result),
                    onSave: { save(result) },
                    onStartNew: clearEverything
                )
            }
            .alert("Is this right?", isPresented: isAskingQuestions) {
                Button("Go Back", role: .cancel) {}
                Button("Yes, Continue") {
                    model.confirmQuestions()
                    shownResult = model.result
                }
            } message: {
                Text(model.questions.joined(separator: "\n\n"))
            }
            .alert("Remove this employee?", isPresented: isAskingToRemove, presenting: employeeToRemove) { employee in
                Button("Cancel", role: .cancel) {}
                Button("Remove", role: .destructive) { model.removeEmployee(employee.id) }
            } message: { employee in
                Text("This removes \(model.displayName(of: employee)) and what you typed for them.")
            }
            .clearAlert(isPresented: $isAskingToClear, onClear: clearEverything)
        }
        .tint(Theme.primaryGreen)
        .sheet(item: $editedEmployee) { employee in
            EmployeeEditor(model: model, entry: employee)
        }
        .sheet(isPresented: $isShowingHistory) {
            HistoryView(store: store)
        }
        .messageAlert($model.errorMessage)
        .messageAlert($store.errorMessage, isActive: !isShowingHistory)
    }

    // MARK: - Parts of the screen

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("TipSera")
                    .font(.system(.largeTitle, weight: .heavy))
                    .foregroundStyle(Theme.darkGreen)
                    .accessibilityAddTraits(.isHeader)
                Text("Fair tips. Fair shares.")
                    .font(.callout)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer()
            settingsMenu
        }
        .padding(.horizontal, 4)
    }

    private var settingsMenu: some View {
        Menu {
            Button("Saved Splits (\(store.savedSplits.count))", systemImage: "bookmark") {
                isTyping = false
                isShowingHistory = true
            }
            Button("Reset Calculator", systemImage: "arrow.clockwise") {
                isTyping = false
                isAskingToClear = true
            }
            .disabled(!model.hasInput)

            Section {
                Link(destination: AppLinks.privacyPolicy) {
                    Label("Privacy Policy", systemImage: "hand.raised")
                }
                Link(destination: AppLinks.support) {
                    Label("Support", systemImage: "questionmark.circle")
                }
            }
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Theme.darkGreen)
                .frame(width: 48, height: 48)
                .background(Theme.paleText, in: Circle())
        }
        .accessibilityLabel("Settings")
    }

    private var employeeList: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Text("Employees")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.primaryText)
                    .accessibilityAddTraits(.isHeader)
                Text("\(model.employees.count)")
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.primaryText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Theme.border, in: RoundedRectangle(cornerRadius: 9))
                Spacer()
                addButton
            }

            ForEach(model.employees) { employee in
                EmployeeRow(
                    name: model.displayName(of: employee),
                    details: model.details(of: employee),
                    onEdit: { edit(employee) },
                    onRemove: { remove(employee) }
                )
            }

            Button {
                edit(EmployeeEntry())
            } label: {
                Label("Add employee", systemImage: "plus.circle")
            }
            .buttonStyle(.dashedAction)
        }
    }

    private var addButton: some View {
        Button {
            edit(EmployeeEntry())
        } label: {
            Label("Add", systemImage: "plus")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.darkGreen)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.primaryGreen, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var calculateButton: some View {
        Button {
            isTyping = false
            model.calculate()
            shownResult = model.result
        } label: {
            Label("Calculate Tip Split", systemImage: "plus.forwardslash.minus")
        }
        .buttonStyle(.filledAction)
        .padding(.top, 10)
    }

    // MARK: - Actions

    private func edit(_ employee: EmployeeEntry) {
        isTyping = false
        editedEmployee = employee
    }

    private func remove(_ employee: EmployeeEntry) {
        isTyping = false

        // Ask first when something would be lost.
        if employee.hasInput && model.employees.count > 1 {
            employeeToRemove = employee
        } else {
            model.removeEmployee(employee.id)
        }
    }

    private func save(_ result: TipDistribution) {
        if store.add(result: result) {
            savedResult = result
        }
    }

    private func isSaved(_ result: TipDistribution) -> Bool {
        savedResult == result && store.savedSplits.contains { $0.result == result }
    }

    private func clearEverything() {
        model.reset()
        savedResult = nil
        shownResult = nil
    }

    // MARK: - Pop-ups

    private var isAskingQuestions: Binding<Bool> {
        Binding(
            get: { !model.questions.isEmpty },
            set: { if !$0 { model.dismissQuestions() } }
        )
    }

    private var isAskingToRemove: Binding<Bool> {
        Binding(
            get: { employeeToRemove != nil },
            set: { if !$0 { employeeToRemove = nil } }
        )
    }
}

#Preview {
    ContentView()
}
