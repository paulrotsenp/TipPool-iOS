import SwiftUI

struct ContentView: View {
    @State private var model = TipPoolModel()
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
                        if model.result != nil {
                            withAnimation { proxy.scrollTo("results", anchor: .top) }
                        }
                    }
                    .buttonStyle(.primaryAction)

                    results
                        .id("results")

                    Button("Reset Calculator") {
                        isTyping = false
                        model.reset()
                    }
                    .buttonStyle(.secondaryAction)
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar {
            // The number keypads have no return key.
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isTyping = false }
            }
        }
        .alert(
            model.errorMessage ?? "",
            isPresented: Binding(
                get: { model.errorMessage != nil },
                set: { if !$0 { model.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("TipPool")
                .font(.largeTitle.bold())
                .foregroundStyle(Theme.darkGreen)
                .accessibilityAddTraits(.isHeader)
            Text("Fair tips. Fair shares.")
                .font(.callout)
                .foregroundStyle(Theme.secondaryText)
        }
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TOTAL POOLED TIPS")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.primaryGreen)
            TextField(
                "Total pooled tips",
                text: Binding(get: { model.totalTips }, set: { model.setTotalTips($0) }),
                prompt: Text("$0.00").foregroundStyle(Theme.secondaryText)
            )
            .font(.title.bold())
            .keyboardType(.decimalPad)
            .focused($isTyping)
            .inputBox(padding: 16)
        }
        .card(padding: 20)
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

                ShareLink(item: ResultFormatter.shareMessage(result)) {
                    Text("Share Results")
                }
                .buttonStyle(.primaryAction)
            }
        } else {
            Text("Tip distribution will appear here")
                .font(.body)
                .foregroundStyle(Theme.primaryText)
                .card(padding: 20)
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
