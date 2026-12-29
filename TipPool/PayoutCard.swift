import SwiftUI

struct PayoutCard: View {
    let payout: Payout

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(payout.employee.name)
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                    Text(ResultFormatter.time(hours: payout.employee.hours, minutes: payout.employee.minutes) + " worked")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Text(ResultFormatter.money(payout.cents))
                    .font(.title2.bold())
                    .foregroundStyle(Theme.primaryGreen)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.lightGreen)
                    Capsule()
                        .fill(Theme.primaryGreen)
                        .frame(width: geometry.size.width * CGFloat(payout.percentHundredths) / 10_000)
                }
            }
            .frame(height: 8)
            .padding(.top, 8)
            .accessibilityHidden(true)

            Text(ResultFormatter.percent(payout.percentHundredths) + " of total tips")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .card()
        .accessibilityElement(children: .combine)
    }
}
