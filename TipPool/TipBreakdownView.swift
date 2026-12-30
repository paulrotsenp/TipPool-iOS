import SwiftUI

/// The second screen: who gets how much.
struct TipBreakdownView: View {
    let result: TipDistribution
    let isSaved: Bool
    let onSave: () -> Void
    let onStartNew: () -> Void

    @State private var isAskingToClear = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                totalCard

                Text("Employee Payouts")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.primaryText)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 8)

                ForEach(result.payouts) { PayoutCard(payout: $0) }

                buttons
                    .padding(.top, 16)
            }
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Tip Breakdown")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Tip Breakdown")
                    .font(.title2.bold())
                    .foregroundStyle(Theme.darkGreen)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .clearAlert(isPresented: $isAskingToClear, onClear: onStartNew)
    }

    private var totalCard: some View {
        VStack(spacing: 8) {
            Text("Total Distributed")
                .font(.headline)
                .foregroundStyle(Theme.paleText)
            Text(ResultFormatter.money(result.totalCents))
                .font(.largeTitle.bold())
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
                    value: ResultFormatter.money(result.centsPerHour)
                )
            )
        }
        .greenCard()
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

            Button {
                isAskingToClear = true
            } label: {
                Label("Start New Calculation", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.outlinedAction)
        }
    }
}
