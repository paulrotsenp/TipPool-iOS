import SwiftUI

struct ContentView: View {
    @State private var model = TipPoolModel()
    @State private var store = SavedSplitStore()
    @State private var isSaved = false
    @State private var isShowingHistory = false
    @State private var isAskingToReset = false
    @FocusState private var isTyping: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    tipsCard

                    Text("Employees")
                        .font(.title2.bold())
                        .foregroundStyle(Theme.primaryText)
                        .padding(.top, 8)

                    ForEach(model.employees) { employee in
                        EmployeeCard(
                            name: binding(\.name, of: employee.id),
                            tips: binding(\.tips, of: employee.id),
                            hours: binding(\.hours, of: employee.id),
                            minutes: binding(\.minutes, of: employee.id),
                            isTyping: $isTyping,
                            onRemove: { model.removeEmployee(employee.id) }
                        )
                    }

                    Button("+ Add Employee") { model.addEmployee() }
                        .buttonStyle(.secondaryAction)

                    Button("Calculate Tips") {
                        isTyping = false
                        model.calculate()
                        scrollToResults(proxy)
                    }
                    .buttonStyle(.primaryAction)

                    results
                        .id("results")

                    Button("Reset Calculator") {
                        isTyping = false
                        isAskingToReset = model.hasInput
                    }
                    .buttonStyle(.secondaryAction)

                    Button("Saved Splits (\(store.savedSplits.count))") {
                        isTyping = false
                        isShowingHistory = true
                    }
                    .buttonStyle(.secondaryAction)

                    links
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .alert(
                "Is this right?",
                isPresented: Binding(
                    get: { !model.questions.isEmpty },
                    set: { if !$0 { model.dismissQuestions() } }
                )
            ) {
                Button("Go Back", role: .cancel) {}
                Button("Yes, Continue") {
                    model.confirmQuestions()
                    scrollToResults(proxy)
                }
            } message: {
                Text(model.questions.joined(separator: "\n\n"))
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                // Keeps scrolled content from showing behind the clock and battery.
                Color.clear
                    .frame(height: 0)
                    .background(Theme.background)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .sheet(isPresented: $isShowingHistory) {
            HistoryView(store: store)
        }
        .onChange(of: model.result) {
            // A new result can be saved again.
            isSaved = false
        }
        .toolbar {
            // The number keypads have no return key.
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isTyping = false }
            }
        }
        .messageAlert($model.errorMessage)
        .messageAlert($store.errorMessage, isActive: !isShowingHistory)
        .alert("Clear everything?", isPresented: $isAskingToReset) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) { model.reset() }
        } message: {
            Text("This clears the tips, names and hours on this screen. Your saved splits stay.")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("TipSera")
                .font(.largeTitle.bold())
                .foregroundStyle(Theme.darkGreen)
                .accessibilityAddTraits(.isHeader)
            Text("Fair tips. Fair shares.")
                .font(.callout)
                .foregroundStyle(Theme.secondaryText)
        }
    }

    private var links: some View {
        HStack(spacing: 24) {
            Link("Privacy Policy", destination: AppLinks.privacyPolicy)
            Link("Support", destination: AppLinks.support)
        }
        .font(.subheadline)
        .tint(Theme.primaryGreen)
        .frame(maxWidth: .infinity, minHeight: 44)
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TOTAL POOLED TIPS")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.primaryGreen)

            if model.hasEmployeeTips {
                // The total is added up from the employee cards.
                Text(employeeTipsTotal)
                    .font(.title.bold())
                    .foregroundStyle(Theme.primaryText)
                Text("Added up from each employee's tips")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            } else {
                TextField(
                    "Total pooled tips",
                    text: Binding(get: { model.totalTips }, set: { model.setTotalTips($0) }),
                    prompt: Text("$0.00").foregroundStyle(Theme.secondaryText)
                )
                .font(.title.bold())
                .keyboardType(.decimalPad)
                .focused($isTyping)
                .accessibilityLabel("Total pooled tips")
                .inputBox(padding: 16)
                Text("Or enter each employee's tips below")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .card(padding: 20)
    }

    // Shows a dash while a typed amount is not a valid number.
    private var employeeTipsTotal: String {
        guard let cents = try? model.addEmployeeTips() else { return "—" }
        return ResultFormatter.money(cents)
    }

    @ViewBuilder
    private var results: some View {
        if let result = model.result {
            VStack(spacing: 16) {
                Text(ResultFormatter.summary(result))
                    .font(.body)
                    .lineSpacing(6)
                    .foregroundStyle(Theme.primaryText)
                    .card(padding: 20)

                ForEach(result.payouts) { PayoutCard(payout: $0) }

                // Save this split to the phone, only once.
                Button(isSaved ? "Saved ✓" : "Save Split") {
                    isSaved = store.add(result: result)
                }
                .buttonStyle(.secondaryAction)
                .disabled(isSaved)
                .opacity(isSaved ? 0.6 : 1)

                ShareLink(item: ResultFormatter.shareMessage(result)) {
                    Text("Share Results")
                }
                .buttonStyle(.primaryAction)
            }
        } else {
            VStack(spacing: 10) {
                Image(systemName: "dollarsign.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Theme.primaryGreen)
                    .accessibilityHidden(true)

                Text("No results yet")
                    .font(.headline)
                    .foregroundStyle(Theme.primaryText)

                Text("Enter the tips and hours, then tap Calculate Tips.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .card(padding: 20)
        }
    }

    private func scrollToResults(_ proxy: ScrollViewProxy) {
        if model.result != nil {
            withAnimation { proxy.scrollTo("results", anchor: .top) }
        }
    }

    private func binding(_ field: WritableKeyPath<EmployeeEntry, String>, of id: UUID) -> Binding<String> {
        Binding(
            get: { model.field(field, of: id) },
            set: { model.setField(field, of: id, to: $0) }
        )
    }
}

#Preview {
    ContentView()
}
