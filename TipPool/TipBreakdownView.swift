import SwiftUI

/// The second screen: who gets how much.
struct TipBreakdownView: View {
    let result: TipDistribution
    let isSaved: Bool
    let myTips: MyTipsStore
    let onSave: () -> Void
    let onStartNew: () -> Void

    @State private var isAskingToClear = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                totalCard

                if !result.tipOuts.isEmpty {
                    tipOutCard
                }

                Text("Employee Payouts")
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(Theme.primaryText)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 8)

                ForEach(result.payouts) { PayoutCard(payout: $0, currency: result.currency) }

                buttons
                    .padding(.top, 16)
            }
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Tip Breakdown")
        .navigationBarTitleDisplayMode(.inline)
        .solidTitleBar()
        .toolbar {
            ScreenTitle("Tip Breakdown")
        }
        .clearAlert(isPresented: $isAskingToClear, onClear: onStartNew)
    }

    private var totalCard: some View {
        VStack(spacing: 8) {
            Text("Total Distributed")
                .font(.headline)
                .foregroundStyle(Theme.paleText)
            Text(ResultFormatter.money(result.totalCents, result.currency))
                .font(.largeTitle.weight(.heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Label("All tips accounted for", systemImage: "checkmark.circle")
                .font(.subheadline)
                .foregroundStyle(Theme.paleText)
                .padding(.bottom, 8)

            StatPair(
                first: StatItem(
                    icon: "clock",
                    title: "Total Hours",
                    value: ResultFormatter.decimalHours(result.totalMinutes)
                ),
                second: StatItem(
                    icon: "dollarsign.circle",
                    title: "Tips per Hour",
                    value: ResultFormatter.money(result.centsPerHour, result.currency)
                )
            )
        }
        .greenCard()
    }

    private var tipOutCard: some View {
        VStack(spacing: 10) {
            Text("Tip Out")
                .font(.title3.weight(.heavy))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)

            ForEach(result.tipOuts, id: \.self) { tipOut in
                tipOutLine(tipOut.name, tipOut.cents)

                ForEach(tipOut.people, id: \.self) { person in
                    let worked = ResultFormatter.time(hours: person.minutes / 60, minutes: person.minutes % 60)
                    tipOutLine("\(person.name) · \(worked)", person.cents)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .padding(.leading, 14)
                }
            }

            Divider()
            tipOutLine("Left to split", result.splitCents)
                .fontWeight(.semibold)
        }
        .foregroundStyle(Theme.primaryText)
        .card()
    }

    private func tipOutLine(_ name: String, _ cents: Int) -> some View {
        HStack {
            Text(name)
            Spacer(minLength: 8)
            Text(ResultFormatter.money(cents, result.currency))
        }
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            ShareLink(item: ResultFormatter.shareMessage(result)) {
                Label("Share Results", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.filledAction)

            // Save this split to the phone, only once.
            Button(action: onSave) {
                Label(isSaved ? "Saved" : "Save Split", systemImage: isSaved ? "checkmark" : "bookmark")
            }
            .buttonStyle(.outlinedAction)
            .disabled(isSaved)
            .opacity(isSaved ? 0.6 : 1)

            AddToMyTipsButton(result: result, store: myTips)

            Button {
                isAskingToClear = true
            } label: {
                Label("Start New Calculation", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.outlinedAction)
        }
    }
}
