import Foundation

enum ResultFormatter {
    static func money(_ cents: Int) -> String { "$" + hundredths(cents) }

    static func percent(_ value: Int) -> String { hundredths(value) + "%" }

    static func time(hours: Int, minutes: Int) -> String { "\(hours)h \(minutes)m" }

    static func summary(_ result: TipDistribution) -> String {
        """
        TOTAL DISTRIBUTED
        \(money(result.totalCents))

        Total working time: \(time(hours: result.totalMinutes / 60, minutes: result.totalMinutes % 60))
        Tips per hour: \(money(result.centsPerHour))
        """
    }

    static func shareMessage(_ result: TipDistribution) -> String {
        let lines = result.payouts.map { payout in
            let worked = time(hours: payout.employee.hours, minutes: payout.employee.minutes)
            return "\n\(payout.employee.name): \(money(payout.cents)) (\(worked))"
        }
        return "TipPool - Tip Distribution\n\n" + summary(result) + "\n\nEmployee Payouts\n" + lines.joined()
    }

    private static func hundredths(_ value: Int) -> String {
        let fraction = value % 100
        return "\(value / 100).\(fraction < 10 ? "0" : "")\(fraction)"
    }
}
