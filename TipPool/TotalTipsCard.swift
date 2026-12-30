import SwiftUI

/// The green card on the main screen. In Pooled Tips the total is typed here,
/// in Individual Tips it is added up from the employees.
struct TotalTipsCard: View {
    let model: TipPoolModel
    var isTyping: FocusState<Bool>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Total Pooled Tips", systemImage: "dollarsign.circle")
                .font(.headline)
                .foregroundStyle(Theme.paleText)

            if model.tipMode == .pooled {
                typedTotal
            } else {
                addedTotal
            }

            StatPair(
                first: StatItem(icon: "person.2", title: "Employees", value: "\(model.employees.count)"),
                second: StatItem(icon: "clock", title: "Total Hours", value: totalHours)
            )
        }
        .greenCard()
    }

    private var typedTotal: some View {
        ZStack(alignment: .leading) {
            HStack(spacing: 2) {
                Text(model.currency.symbol)
                    .accessibilityHidden(true)
                TextField(
                    "Total pooled tips",
                    text: Binding(get: { model.totalTips }, set: { model.setTotalTips($0) }),
                    prompt: Text("0.00").foregroundStyle(.white.opacity(0.6))
                )
                .keyboardType(.decimalPad)
                .focused(isTyping)
                .tint(.white)
                .accessibilityLabel("Total pooled tips")
            }
            .opacity(finishedTotal == nil ? 1 : 0.011)

            // After typing, 1000 is shown as 1,000.00 with its sign. Tapping it types again.
            if let finishedTotal {
                Text(finishedTotal)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .font(.title.bold())
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.18), lineWidth: 1))
        .contentShape(Rectangle())
        .onTapGesture { isTyping.wrappedValue = true }
    }

    private var addedTotal: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(formattedTotal ?? model.money(0))
                .font(.title.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text("Added up from each employee's tips")
                .font(.subheadline)
                .foregroundStyle(Theme.paleText)
        }
        .accessibilityElement(children: .combine)
    }

    /// Nil while the amount is still being typed.
    private var finishedTotal: String? {
        isTyping.wrappedValue ? nil : formattedTotal
    }

    /// Nil when the total is blank or not a valid amount.
    private var formattedTotal: String? {
        guard let cents = try? model.totalCents() else { return nil }
        return model.money(cents)
    }

    private var totalHours: String {
        guard let minutes = try? model.totalMinutes() else { return "—" }
        return ResultFormatter.decimalHours(minutes)
    }
}
