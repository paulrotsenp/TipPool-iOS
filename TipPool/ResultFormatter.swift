import Foundation

enum ResultFormatter {
    static func money(_ cents: Int) -> String {
        let dollars = (cents / 100).formatted(.number.locale(Locale(identifier: "en_US")))
        return "$" + dollars + "." + twoDigits(cents % 100)
    }

    static func percent(_ value: Int) -> String { "\(value / 100).\(twoDigits(value % 100))%" }

    static func time(hours: Int, minutes: Int) -> String { "\(hours)h \(twoDigits(minutes))m" }

    /// Total time as decimal hours, like 19.0 hrs.
    static func decimalHours(_ totalMinutes: Int) -> String {
        let tenths = (totalMinutes + 3) / 6
        return "\(tenths / 10).\(tenths % 10) hrs"
    }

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
        return "TipSera - Tip Distribution\n\n" + summary(result) + "\n\nEmployee Payouts\n" + lines.joined()
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
