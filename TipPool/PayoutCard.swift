import SwiftUI

/// One employee's share, with a bar that shows their part of the total.
struct PayoutCard: View {
    let payout: Payout
    let currency: Currency

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))

        VStack(alignment: .leading, spacing: 12) {
            layout {
                HStack(spacing: 14) {
                    InitialBadge(name: payout.employee.name)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(payout.employee.name)
                            .font(.headline)
                            .foregroundStyle(Theme.primaryText)
                            .lineLimit(2)
                        Text(details)
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                    }

                    Spacer(minLength: 0)
                }

                Text(ResultFormatter.money(payout.cents, currency))
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(Theme.primaryGreen)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .layoutPriority(1)
            }

            bar
        }
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }

    private var details: String {
        let time = ResultFormatter.time(hours: payout.employee.hours, minutes: payout.employee.minutes)
        let role = payout.employee.role.map { $0 + " · " } ?? ""
        return "\(role)\(time) · \(ResultFormatter.percent(payout.percentHundredths))"
    }

    private var bar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.barGreen)
                Capsule()
                    .fill(Theme.primaryGreen)
                    .frame(width: geometry.size.width * CGFloat(payout.percentHundredths) / 10_000)
            }
        }
        .frame(height: 10)
        .accessibilityHidden(true)
    }
}
