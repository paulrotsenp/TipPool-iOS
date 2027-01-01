import SwiftUI

/// The main screen: the total, the employees and the Calculate button.
struct ContentView: View {
    @State private var model = TipPoolModel()
    @State private var store = SavedSplitStore()
    @State private var team = TeamStore()
    @State private var rules = RulesStore()
    @State private var schedule = ScheduleStore()
    @State private var pro = ProStore()
    @State private var editedEmployee: EmployeeEntry?
    @State private var employeeToRemove: EmployeeEntry?
    @State private var shownResult: TipDistribution?
    @State private var savedResult: TipDistribution?
    @State private var isShowingHistory = false
    @State private var isChoosingNames = false
    @State private var isShowingPro = false
    @State private var isShowingSettings = false
    @AppStorage("currency") private var currency = Currency.usd
    @AppStorage("haptics") private var hasHaptics = true
    @FocusState private var isTyping: Bool
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.scenePhase) private var scenePhase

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
            .navigationDestination(isPresented: $isShowingSettings) {
                SettingsView(
                    pro: pro,
                    store: store,
                    team: team,
                    rules: rules,
                    schedule: schedule,
                    canReset: model.hasInput,
                    onShowSavedSplits: { isShowingHistory = true },
                    onReset: clearEverything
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
        }
        .tint(Theme.primaryGreen)
        .sheet(item: $editedEmployee) { employee in
            EmployeeEditor(model: model, team: team, entry: employee, isPro: pro.isPro)
        }
        .sheet(isPresented: $isChoosingNames) {
            TeamPicker(model: model, team: team)
        }
        .sheet(isPresented: $isShowingPro) {
            ProView(pro: pro)
        }
        .sheet(isPresented: $isShowingHistory) {
            HistoryView(store: store)
        }
        .task { await pro.watch() }
        .onChange(of: scenePhase) {
            // The subscription can end while the app is in the background.
            if scenePhase == .active { Task { await pro.refresh() } }
        }
        .onChange(of: activeRules, initial: true) { model.setRules(activeRules) }
        .onChange(of: currency, initial: true) { model.setCurrency(currency) }
        .sensoryFeedback(trigger: model.tipMode) { hasHaptics ? .selection : nil }
        .sensoryFeedback(trigger: shownResult) { _, new in hasHaptics && new != nil ? .success : nil }
        .sensoryFeedback(trigger: savedResult) { _, new in hasHaptics && new != nil ? .success : nil }
        .sensoryFeedback(trigger: model.errorMessage) { _, new in hasHaptics && new != nil ? .error : nil }
        .messageAlert($model.errorMessage)
        .messageAlert($store.errorMessage, isActive: !isShowingHistory)
        .messageAlert($team.errorMessage, isActive: !isChoosingNames && editedEmployee == nil)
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
            settingsButton
        }
        .padding(.horizontal, 4)
    }

    private var settingsButton: some View {
        Button {
            isTyping = false
            isShowingSettings = true
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Theme.darkGreen)
                .frame(width: 48, height: 48)
                .background(Theme.lightGreen, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Settings")
    }

    private var employeeList: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Text("Employees")
                    .font(.title3.weight(.heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(Theme.primaryText)
                    .accessibilityAddTraits(.isHeader)
                Text("\(model.employees.count)")
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.primaryText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Theme.border, in: RoundedRectangle(cornerRadius: 9))
                Spacer()
                // Very large text leaves no room here. The button below the list does the same.
                if !textSize.isAccessibilitySize {
                    addButton
                }
            }

            if pro.isPro {
                TimeBox(
                    title: "Shift Start",
                    time: model.shiftStart,
                    suggestion: ShiftTime(hour: 16),
                    onPick: model.setShiftStart
                )
            }

            if !plannedShifts.isEmpty {
                Button {
                    isTyping = false
                    model.addShifts(plannedShifts, team: team.members)
                } label: {
                    Label("Add \(plannedShifts.count) from the schedule", systemImage: "calendar")
                }
                .buttonStyle(.outlinedAction)
            }

            ForEach(model.employees) { employee in
                EmployeeRow(
                    name: model.displayName(of: employee),
                    details: model.details(of: employee),
                    onEdit: { edit(employee) },
                    onRemove: { remove(employee) }
                )
            }

            if !pro.isPro || !team.members.isEmpty {
                Button {
                    isTyping = false
                    if pro.isPro { isChoosingNames = true } else { isShowingPro = true }
                } label: {
                    Label("Choose saved names", systemImage: pro.isPro ? "person.2" : "lock")
                }
                .buttonStyle(.outlinedAction)
            }

            Button {
                edit(EmployeeEntry())
            } label: {
                Label("Add employee", systemImage: "plus.circle")
            }
            .buttonStyle(.dashedAction)
        }
    }

    /// Without Pro, tips are split by hours.
    private var activeRules: SplitRules {
        pro.isPro ? rules.rules : SplitRules()
    }

    /// Today's planned people who aren't in the list yet.
    private var plannedShifts: [PlannedShift] {
        guard pro.isPro else { return [] }
        return schedule.shifts(on: ShiftDay.working()).filter { !model.isInShift($0.name) }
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
        isShowingSettings = false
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
